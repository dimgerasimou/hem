// SPDX-License-Identifier: GPL-3.0-or-later
// Stays registered with polkit, and starts a program that asks for the password
// when polkit wants one:
//   hem-password PROGRAM [ARGUMENT...]
// The program finds a socket in $HEM_PASSWORD and gets JSON lines from it:
//   {"action", "message", "icon", "people": [{"user", "name"}]}
//   {"ask", "visible"}, {"say", "error"}, {"failed"}, {"done"}
// It sends "answer TEXT", "person INDEX" or "cancel".

#define _DEFAULT_SOURCE
#define POLKIT_AGENT_I_KNOW_API_IS_SUBJECT_TO_CHANGE

#include <gio/gio.h>
#include <gio/gunixsocketaddress.h>
#include <glib-unix.h>
#include <polkitagent/polkitagent.h>
#include <pwd.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/prctl.h>
#include <sys/resource.h>
#include <sys/stat.h>
#include <unistd.h>

static constexpr int END_TIMEOUT_MS = 2000;
static constexpr unsigned MAX_UNASKED = 3;

typedef struct {
	GTask *task; // null once polkit has its answer
	GCancellable *cancellable;
	gulong cancelled;
	char *introduction;
	char *cookie;
	GPtrArray *people;
	unsigned person;
	PolkitAgentSession *session;
	GSubprocess *prompt;
	GSocketConnection *connection;
	GSource *incoming;
	guint timeout;
	unsigned unasked; // times it was refused without an answer
	bool answered;
} Request;

typedef struct {
	PolkitAgentListener parent;
} Agent;

typedef struct {
	PolkitAgentListenerClass parent;
} AgentClass;

G_DEFINE_TYPE(Agent, agent, POLKIT_AGENT_TYPE_LISTENER)

static GMainLoop *loop;
static char **program;
static GQueue waiting = G_QUEUE_INIT;
static Request *current;

// what was typed, until it is sent on
static char typed[4096];
static size_t typed_length;

static void begin_session(Request *request);
static void next_request(void);

static void forget_typed(void)
{
	explicit_bzero(typed, sizeof(typed));
	typed_length = 0;
}

static void append_json(GString *line, const char *text)
{
	g_string_append_c(line, '"');
	for (const unsigned char *c = (const unsigned char *)(text ? text : ""); *c; c++) {
		if (*c == '"' || *c == '\\')
			g_string_append_printf(line, "\\%c", *c);
		else if (*c < 0x20)
			g_string_append_printf(line, "\\u%04x", *c);
		else
			g_string_append_c(line, (char)*c);
	}
	g_string_append_c(line, '"');
}

static void tell(Request *request, const char *line)
{
	if (!request->connection)
		return;
	GOutputStream *out = g_io_stream_get_output_stream(G_IO_STREAM(request->connection));
	g_output_stream_write_all(out, line, strlen(line), nullptr, nullptr, nullptr);
}

static void tell_text(Request *request, const char *key, const char *text, const char *flag, bool on)
{
	g_autoptr(GString) line = g_string_new(nullptr);
	g_string_printf(line, "{\"%s\":", key);
	append_json(line, text);
	g_string_append_printf(line, ",\"%s\":%s}\n", flag, on ? "true" : "false");
	tell(request, line->str);
}

static void end_session(Request *request)
{
	if (!request->session)
		return;
	g_signal_handlers_disconnect_by_data(request->session, request);
	polkit_agent_session_cancel(request->session);
	g_clear_object(&request->session);
}

static void free_request(Request *request)
{
	end_session(request);
	if (request->incoming) {
		g_source_destroy(request->incoming);
		g_source_unref(request->incoming);
	}
	g_clear_handle_id(&request->timeout, g_source_remove);
	g_clear_object(&request->connection);
	g_clear_object(&request->prompt);
	g_clear_object(&request->cancellable);
	g_ptr_array_unref(request->people);
	g_free(request->introduction);
	g_free(request->cookie);
	g_free(request);
}

static gboolean on_prompt_stuck(gpointer data)
{
	Request *request = data;
	request->timeout = 0;
	g_subprocess_force_exit(request->prompt);
	return G_SOURCE_REMOVE;
}

// Gives polkit its answer. The request itself ends with the prompt, which may
// still be going away.
static void answer_polkit(Request *request, bool allowed)
{
	if (!request->task)
		return;
	end_session(request);
	g_clear_signal_handler(&request->cancelled, request->cancellable);
	forget_typed();

	GTask *task = g_steal_pointer(&request->task);
	if (allowed)
		g_task_return_boolean(task, true);
	else
		g_task_return_new_error(task, POLKIT_ERROR, POLKIT_ERROR_CANCELLED, "Cancelled");
	g_object_unref(task);

	if (request != current) {
		g_queue_remove(&waiting, request);
		free_request(request);
		return;
	}
	tell(request, "{\"done\":true}\n");
	if (request->prompt)
		request->timeout = g_timeout_add(END_TIMEOUT_MS, on_prompt_stuck, request);
}

static void on_cancelled(GCancellable *, gpointer data)
{
	answer_polkit(data, false);
}

static void on_request(PolkitAgentSession *, const char *text, gboolean visible, gpointer data)
{
	tell_text(data, "ask", text, "visible", visible);
}

static void on_error(PolkitAgentSession *, const char *text, gpointer data)
{
	tell_text(data, "say", text, "error", true);
}

static void on_info(PolkitAgentSession *, const char *text, gpointer data)
{
	tell_text(data, "say", text, "error", false);
}

static void on_completed(PolkitAgentSession *session, gboolean allowed, gpointer data)
{
	Request *request = data;
	g_signal_handlers_disconnect_by_data(session, request);
	g_clear_object(&request->session);
	if (allowed) {
		answer_polkit(request, true);
		return;
	}
	request->unasked = request->answered ? 0 : request->unasked + 1;
	if (request->unasked > MAX_UNASKED) {
		answer_polkit(request, false);
		return;
	}
	tell(request, "{\"failed\":true}\n");
	begin_session(request);
}

static void begin_session(Request *request)
{
	request->answered = false;
	request->session = polkit_agent_session_new(request->people->pdata[request->person], request->cookie);
	g_signal_connect(request->session, "request", G_CALLBACK(on_request), request);
	g_signal_connect(request->session, "show-error", G_CALLBACK(on_error), request);
	g_signal_connect(request->session, "show-info", G_CALLBACK(on_info), request);
	g_signal_connect(request->session, "completed", G_CALLBACK(on_completed), request);
	polkit_agent_session_initiate(request->session);
}

static void read_command(Request *request, const char *command)
{
	if (g_str_has_prefix(command, "answer ")) {
		request->answered = true;
		if (request->session)
			polkit_agent_session_response(request->session, command + strlen("answer "));
	} else if (g_str_has_prefix(command, "person ")) {
		unsigned long person = strtoul(command + strlen("person "), nullptr, 10);
		if (person < request->people->len) {
			end_session(request);
			request->person = (unsigned)person;
			begin_session(request);
		}
	} else if (strcmp(command, "cancel") == 0) {
		answer_polkit(request, false);
	}
}

static gboolean on_typed(GSocket *socket, GIOCondition, gpointer data)
{
	Request *request = data;
	gssize count = g_socket_receive(socket, typed + typed_length, sizeof(typed) - typed_length, nullptr, nullptr);
	if (count <= 0) {
		// the prompt is gone
		answer_polkit(request, false);
		return G_SOURCE_REMOVE;
	}
	typed_length += (size_t)count;

	char *end;
	while (request->task && (end = memchr(typed, '\n', typed_length))) {
		*end = '\0';
		size_t length = (size_t)(end - typed) + 1;
		read_command(request, typed);
		if (!request->task)
			break;
		memmove(typed, end + 1, typed_length - length);
		typed_length -= length;
		explicit_bzero(typed + typed_length, length);
	}
	if (!request->task || typed_length == sizeof(typed))
		forget_typed();
	return G_SOURCE_CONTINUE;
}

static gboolean on_connection(GSocketService *, GSocketConnection *connection, GObject *, gpointer)
{
	GSocket *socket = g_socket_connection_get_socket(connection);
	g_autoptr(GCredentials) peer = g_socket_get_credentials(socket, nullptr);
	const char *pid = current && current->prompt ? g_subprocess_get_identifier(current->prompt) : nullptr;
	if (!peer || !pid || !current->task || current->connection ||
	    g_credentials_get_unix_pid(peer, nullptr) != atoi(pid))
		return true;

	Request *request = current;
	request->connection = g_object_ref(connection);
	request->incoming = g_socket_create_source(socket, G_IO_IN | G_IO_HUP, nullptr);
	g_source_set_callback(request->incoming, G_SOURCE_FUNC(on_typed), request, nullptr);
	g_source_attach(request->incoming, nullptr);
	tell(request, request->introduction);
	begin_session(request);
	return true;
}

static void on_prompt_ended(GObject *, GAsyncResult *, gpointer)
{
	answer_polkit(current, false);
	free_request(g_steal_pointer(&current));
	next_request();
}

static void next_request(void)
{
	while (!current && (current = g_queue_pop_head(&waiting))) {
		g_autoptr(GError) error = nullptr;
		current->prompt = g_subprocess_newv((const char *const *)program, G_SUBPROCESS_FLAGS_STDOUT_SILENCE, &error);
		if (current->prompt) {
			g_subprocess_wait_async(current->prompt, nullptr, on_prompt_ended, nullptr);
			return;
		}
		fprintf(stderr, "hem-password: %s\n", error->message);
		answer_polkit(current, false);
		free_request(g_steal_pointer(&current));
	}
}

static GPtrArray *read_people(GList *identities)
{
	GPtrArray *people = g_ptr_array_new_with_free_func(g_object_unref);
	for (GList *i = identities; i; i = i->next) {
		if (POLKIT_IS_UNIX_USER(i->data) && getpwuid((uid_t)polkit_unix_user_get_uid(i->data)))
			g_ptr_array_add(people, g_object_ref(i->data));
	}
	return people;
}

static char *introduce(const char *action, const char *message, const char *icon, GPtrArray *people)
{
	GString *line = g_string_new("{\"action\":");
	append_json(line, action);
	g_string_append(line, ",\"message\":");
	append_json(line, message);
	g_string_append(line, ",\"icon\":");
	append_json(line, icon);
	g_string_append(line, ",\"people\":[");
	for (unsigned i = 0; i < people->len; i++) {
		const struct passwd *user = getpwuid((uid_t)polkit_unix_user_get_uid(people->pdata[i]));
		g_string_append(line, i ? ",{\"user\":" : "{\"user\":");
		append_json(line, user ? user->pw_name : "");
		g_string_append(line, ",\"name\":");
		append_json(line, user ? user->pw_gecos : "");
		g_string_append_c(line, '}');
	}
	g_string_append(line, "]}\n");
	return g_string_free_and_steal(line);
}

static void agent_initiate(PolkitAgentListener *listener, const char *action, const char *message, const char *icon,
                           PolkitDetails *, const char *cookie, GList *identities, GCancellable *cancellable,
                           GAsyncReadyCallback callback, gpointer data)
{
	GTask *task = g_task_new(listener, nullptr, callback, data);
	GPtrArray *people = read_people(identities);
	if (people->len == 0) {
		g_ptr_array_unref(people);
		g_task_return_new_error(task, POLKIT_ERROR, POLKIT_ERROR_FAILED, "Nobody can allow this");
		g_object_unref(task);
		return;
	}

	Request *request = g_new0(Request, 1);
	request->task = task;
	request->people = people;
	request->cookie = g_strdup(cookie);
	request->introduction = introduce(action, message, icon, people);
	if (cancellable) {
		request->cancellable = g_object_ref(cancellable);
		request->cancelled = g_signal_connect(cancellable, "cancelled", G_CALLBACK(on_cancelled), request);
	}
	g_queue_push_tail(&waiting, request);
	next_request();
}

static gboolean agent_finish(PolkitAgentListener *, GAsyncResult *result, GError **error)
{
	return g_task_propagate_boolean(G_TASK(result), error);
}

static void agent_class_init(AgentClass *class)
{
	class->parent.initiate_authentication = agent_initiate;
	class->parent.initiate_authentication_finish = agent_finish;
}

static void agent_init(Agent *)
{
}

static gboolean on_quit(gpointer)
{
	g_main_loop_quit(loop);
	return G_SOURCE_CONTINUE;
}

static bool listen_at(GSocketService *service, const char *path, GError **error)
{
	unlink(path);
	umask(077);
	g_autoptr(GSocketAddress) address = g_unix_socket_address_new(path);
	return g_socket_listener_add_address(G_SOCKET_LISTENER(service), address, G_SOCKET_TYPE_STREAM,
	                                     G_SOCKET_PROTOCOL_DEFAULT, nullptr, nullptr, error);
}

int main(int count, char **arguments)
{
	if (count < 2) {
		fprintf(stderr, "usage: hem-password PROGRAM [ARGUMENT...]\n");
		return 2;
	}
	program = arguments + 1;

	// No crash dumps here or in the prompt, as they could hold a password. Nor
	// may other programs look into this one.
	setrlimit(RLIMIT_CORE, &(struct rlimit){});
	prctl(PR_SET_DUMPABLE, 0);
	mlock(typed, sizeof(typed));
	prctl(PR_SET_PDEATHSIG, SIGTERM);
	setlinebuf(stdout);

	g_autoptr(GError) error = nullptr;
	g_autofree char *path = g_strdup_printf("%s/hem-password.%d", g_get_user_runtime_dir(), getpid());
	g_autoptr(GSocketService) service = g_socket_service_new();
	g_signal_connect(service, "incoming", G_CALLBACK(on_connection), nullptr);
	if (!listen_at(service, path, &error)) {
		fprintf(stderr, "hem-password: %s\n", error->message);
		return 1;
	}
	g_setenv("HEM_PASSWORD", path, true);

	int status = 1;
	g_autoptr(PolkitAgentListener) agent = g_object_new(agent_get_type(), nullptr);
	g_autoptr(PolkitSubject) session = polkit_unix_session_new_for_process_sync(getpid(), nullptr, &error);
	gpointer registered = session ? polkit_agent_listener_register(agent, POLKIT_AGENT_REGISTER_FLAGS_NONE, session,
	                                                               "/org/hem/PolkitAgent", nullptr, &error) : nullptr;
	if (registered) {
		puts("registered");
		loop = g_main_loop_new(nullptr, false);
		g_unix_signal_add(SIGTERM, on_quit, nullptr);
		g_unix_signal_add(SIGINT, on_quit, nullptr);
		g_main_loop_run(loop);
		if (current && current->prompt)
			g_subprocess_force_exit(current->prompt);
		polkit_agent_listener_unregister(registered);
		status = 0;
	} else {
		fprintf(stderr, "hem-password: %s\n", error->message);
	}
	unlink(path);
	return status;
}

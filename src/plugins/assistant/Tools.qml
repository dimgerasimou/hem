// SPDX-License-Identifier: GPL-3.0-or-later
// What the model can use. The searches go by words, as a small model is good at those
// and bad at choosing from a list.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.plugins
import qs.services
import "search.js" as Search

Singleton {
    id: root

    readonly property string web: Plugins.options.assistant.web

    // the commands that only look, by what they are about
    readonly property var _looks: ({
        battery: "upower -i $(upower -e | grep -m1 BAT)",
        memory: "free -h; echo; ps -eo pmem,rss,comm --sort=-rss | head -12",
        processor: "uptime; echo; ps -eo pcpu,pmem,comm --sort=-pcpu | head -12",
        graphics: "nvidia-smi --query-gpu=name,memory.used,memory.total,utilization.gpu,temperature.gpu,power.draw --format=csv 2>/dev/null; lspci | grep -Ei 'vga|3d|display'",
        disks: "df -h -x tmpfs -x devtmpfs -x efivarfs",
        network: "nmcli -g NAME,TYPE,DEVICE,STATE connection show --active; ip -brief address",
        system: "uname -sr; uptime -p; hyprctl version 2>/dev/null | head -1; echo 'services that failed:'; systemctl --failed --no-legend --plain; systemctl --user --failed --no-legend --plain"
    })

    readonly property var _parts: ["windows", ...Object.keys(_looks)]

    function _tool(name, description, properties, required) {
        return { type: "function", function: { name, description,
            parameters: { type: "object", required, properties } } };
    }

    function offered(online) {
        const words = { type: "string", description: "two or three words, such as: cursor hide" };
        return [
            _tool("search_settings", "Searches every option of hem and of Hyprland by its name and description, with what it is set to now",
                { words }, ["words"]),
            _tool("search_log", "Searches the errors and warnings in the system log since the computer started. Without words it gives the last ones",
                { words: { type: "string", description: "a word or two, such as the name of a program, or nothing" } }, []),
            _tool("search_packages", "Searches the installed packages by name, with their versions",
                { words: { type: "string", description: "part of the name" } }, ["words"]),
            _tool("look_at", "Tells how a part of the computer is doing now, or which windows are open and on which tag",
                { part: { type: "string", enum: _parts } }, ["part"]),
            _tool("run_command", "Runs a shell command, after the user said yes. Use pkexec instead of sudo." + (_hem ? " These control hem:\n" + _hem : ""),
                { command: { type: "string" }, reason: { type: "string", description: "what it does, in a few plain words, such as: Start a timer" } },
                ["command", "reason"]),
            ...online && web !== "" ? [_tool("search_web", "Searches the web. Only for what isn't on this computer",
                { words: { type: "string" } }, ["words"])] : [],
            ...online && web !== "" && _readsPages ? [_tool("read_page", "Opens a result of search_web and gives what it says. Use it when the short texts of the results don't answer the question",
                { result: { type: "integer", description: "the number of the result" },
                    words: { type: "string", description: "what to look for in the page, in a few words" } }, ["result", "words"])] : []
        ];
    }

    property var _pages: []                 // what search_web found in this conversation
    property bool _readsPages: false
    property string question: ""
    function forget() {
        _pages = [];
    }

    // how it shows in the conversation
    function shown(name, words, online) {
        const typed = String(words.words ?? "").trim();
        return ({
            search_settings: { text: `Searched the settings for “${typed}”` },
            search_log: { text: typed ? `Searched the log for “${typed}”` : "Read the last errors in the log" },
            search_packages: { text: `Searched the packages for “${typed}”` },
            look_at: { text: `Looked at: ${words.part}` },
            read_page: online && _pages[words.result - 1] && { text: `Read “${_pages[words.result - 1].title}”`, online: true },
            search_web: online && { text: `Searched the web for “${typed}”`, online: true }
        })[name];
    }

    // then(found, links)
    function use(name, words, online, then) {
        const typed = String(words.words ?? "").trim();
        switch (name) {
        case "search_settings":
            return _get(["hyprctl", "descriptions"], text => {
                _hyprland = Search.hyprland(text);
                then(_settings(typed));
            });
        case "search_log":
            return _get(["journalctl", "-b", "-p", "warning", "-o", "cat", "--no-pager", "-n", "2000"],
                text => then(Search.log(text, typed)));
        case "search_packages":
            return _get(["pacman", "-Q"], text => then(Search.lines(text, typed, 25)));
        case "look_at":
            if (words.part === "windows") {
                Compositor.readWindows();
                _windowsFor = then;
                return reading.restart();
            }
            return _looks[words.part] ? _get(["sh", "-c", _looks[words.part]], text => then(Search.cut(text) || "It says nothing."))
                : then(`There is no part "${words.part}"; there are ${_parts.join(", ")}.`);
        case "search_web":
            if (!online || web === "")
                return then("The user didn't allow the web.");
            return _get(["curl", "-sG", "-m", "15", `${web}/search`, "--data-urlencode", `q=${typed}`, "-d", "format=json"], text => {
                const results = Search.web(text, _pages.length + 1);
                _pages = [..._pages, ...results.pages];
                then(results.text, results.links);
            });
        case "read_page":
            if (!online || web === "")
                return then("The user didn't allow the web.");
            // only by its number, so that nobody makes it send something away in an address
            const page = _pages[words.result - 1];
            if (!page)
                return then("There is no such result. Use search_web first, and then the number of a result.");
            return _get(["sh", Quickshell.shellPath("plugins/assistant/page.sh"), page.url], text => {
                const why = text.startsWith("!") ? text.slice(1).trim() : text.trim().length < 200 ? "It has no text without a browser." : "";
                then(why ? `This page couldn't be read. ${why} Try another result.` : `${page.title}\n${page.url}\n\n${Search.page(text, typed, question)}`, [page.url]);
            });
        }
        then(`There is no tool "${name}".`);
    }

    // What goes on by itself, such as a program with a window, stays open.
    function run(command, then) {
        _get(["sh", "-c", `
            out=$(mktemp) || exit
            trap 'rm -f "$out"' EXIT
            trap exit TERM
            setsid sh -c "$1" >"$out" 2>&1 </dev/null &
            started=$!
            timeout 20 tail --pid=$started -f /dev/null &
            wait $!
            if kill -0 $started 2>/dev/null; then end="It is still running."; else wait $started; end="It ended with exit code $?."; fi
            [ -s "$out" ] || printf 'It printed nothing.'
            head -c 2500 "$out"
            [ "$(wc -c <"$out")" -le 2500 ] || printf '\\n(there is more)'
            printf '\\n%s' "$end"`, "sh", command], text => then(Search.cut(text)));
    }

    property var _windowsFor: null
    Timer {
        id: reading
        interval: 200
        onTriggered: {
            const all = [].concat(...Quickshell.screens.map(screen => Compositor.windowsOn(screen.name).map(w =>
                `${w.app}: "${w.title}", ${w.tag < 0 ? "in a scratchpad" : `on tag ${w.tag}`} of ${Monitors.nameOf(screen.name)}`)));
            root._windowsFor?.(Search.cut(all.join("\n")) || "No window is open.");
            root._windowsFor = null;
        }
    }

    function stop() {
        _then = _windowsFor = null;
        process.signal(15);
    }

    property var _then: null
    function _get(command, then) {
        _then = then;
        process.command = ["sh", "-c", 'exec "$@"', "sh", ...command];     // so one that isn't installed ends too
        process.running = true;
    }
    Process {
        id: process
        environment: ({ LC_ALL: "C.UTF-8" })
        stdout: StdioCollector { id: found }
        onExited: {
            const then = root._then;
            root._then = null;
            then?.(found.text);
        }
    }

    // ---- the settings: { name, about, now }

    property string _hem: ""                // its commands, from `hem help`
    property var _hemOptions: []
    property var _hyprland: []

    function prepare() {
        w3m.running = true;
        if (_hem === "")
            hem.running = true;
    }
    property var _waits: null
    function whenReady(then) {
        if (_hem !== "")
            return then();
        _waits = then;
        prepare();
    }

    function _settings(typed) {
        const now = o => o.path.reduce((at, key) => at?.[key], (Config.files.find(f => f.name === o.file)?.values ?? Plugins.options[o.file]));
        const ours = _hemOptions.map(o => Object.assign({}, o, { now: JSON.stringify(now(o)) ?? "not set" }));
        const found = Search.best([..._hyprland, ...ours], typed, 12);
        if (found.length === 0)
            return "Nothing found. Try other words.";
        return [found.some(o => o.hyprland) ? "Hyprland's options are set in Lua: decoration:rounding is hl.config({ decoration = { rounding = 10 } })" : "",
            found.some(o => !o.hyprland) ? "hem's options are in ~/.config/hem, and `hem settings` changes them in a window." : "",
            ...found.map(o => `${o.name} (now ${o.now}): ${o.about}`)].filter(l => l).join("\n");
    }

    // names in a text that look like Hyprland's and aren't
    function unknown(text) {
        return Search.unknown(text, _hyprland.map(o => o.name));
    }

    Process {
        id: w3m
        command: ["sh", "-c", "command -v w3m"]
        onExited: code => root._readsPages = code === 0
    }
    Process {
        id: hem
        command: ["sh", "-c", "hem help; echo =====; hem options; echo =====; hyprctl descriptions"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [commands, options, hyprland] = text.split("=====\n");
                root._hyprland = Search.hyprland(hyprland);
                // without what asks the model itself
                root._hem = commands.replace(/^usage: /, "").replace(/^ *hem assistant .*\n/m, "").replace("|assistant", "").replace(/^ +/gm, "").replace(/ {2,}/g, "  ").trim();
                root._hemOptions = Search.hem(options);
                root._waits?.();
                root._waits = null;
            }
        }
    }
}

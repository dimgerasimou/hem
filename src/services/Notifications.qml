// SPDX-License-Identifier: GPL-3.0-or-later
// Receives the notifications of all programs and keeps them until they are
// dealt with. The list survives a restart of hem, but not of the computer.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import qs.config

Singleton {
    id: root

    property var entries: []            // the newest first
    readonly property var showing: entries.filter(e => e.showing)
    readonly property int unseen: entries.filter(e => !e.seen).length
    property string monitor             // the one in use when the last one came, "" if not known yet
    property int holding: 0             // above 0 they don't go away, such as under the mouse
    readonly property string soundName: "hem-notification"     // in PipeWire
    readonly property alias now: clock.date
    signal removed(entry: var)

    component Entry: QtObject {
        id: entry

        property Notification live: null    // null after a restart of hem: its program can't be reached any more
        property string app
        property string desktop             // the name of its .desktop file, if it says so
        property string icon
        property string symbol              // instead of a picture, for hem's own
        property string image
        property string title
        property string body
        property string code                // to log in with
        property int value: -1              // how far it is, in percent
        property bool urgent: false
        property bool lasting: true         // it goes to the list
        property double time
        property bool seen: false
        property bool showing: false        // on the screen by itself, not only in the list
        property bool fresh: false          // it came just now
        property real seconds
        property var own: []                // the buttons of one that hem made
        readonly property var actions: live?.actions ?? own

        readonly property Timer _leave: Timer {
            interval: entry.seconds * 1000
            running: entry.showing && entry.seconds > 0 && root.holding === 0
            onTriggered: root.putAway(entry)
        }
        readonly property Timer _age: Timer {
            interval: (Config.notifications.timeout.normal || 10) * 1000
            running: entry.fresh && root.holding === 0
            onTriggered: entry.fresh = false
        }
        readonly property Connections _live: Connections {
            target: entry.live
            function onClosed() {
                entry.live = null;
                root._remove(entry);
            }
            // the program changed it
            function onSummaryChanged() { Qt.callLater(root._again, entry); }
            function onBodyChanged() { Qt.callLater(root._again, entry); }
            function onHintsChanged() { Qt.callLater(root._again, entry); }
        }
    }
    Component {
        id: maker
        Entry {}
    }

    // the last one from the screen, but not from the list
    function putAway(entry) {
        entry.showing = false;
        if (!entry.lasting)
            remove(entry);
    }

    function remove(entry) {
        if (entry.live)
            entry.live.dismiss();       // onClosed does the rest
        else
            _remove(entry);
    }

    function clear() {
        for (const entry of entries.slice())
            remove(entry);
    }

    function see() {
        for (const entry of entries) {
            entry.seen = true;
            entry.showing = entry.showing && entry.own.length > 0;
        }
        save.restart();
    }

    // One of hem's own. It shows whatever is quiet, until it is dealt with.
    function post(content) {
        const entry = maker.createObject(null, Object.assign({ lasting: false, time: Date.now(), seen: true }, content));
        entries = [entry, ...entries];
        monitor = Compositor.activeMonitor;
        entry.showing = true;
        entry.fresh = true;
        return entry;
    }

    // goes to what it is about
    function open(entry) {
        const names = [entry.desktop, entry.app];
        const main = entry.actions.find(a => a.identifier === "default");
        if (main)
            main.invoke();
        Compositor.focusApp(names.filter(n => n !== ""));
        if (entries.includes(entry))
            remove(entry);
    }

    function reply(entry, text) {
        entry.live.sendInlineReply(text);
        if (entries.includes(entry))
            remove(entry);
    }

    function copyCode(entry) {
        Quickshell.execDetached(["wl-copy", entry.code]);
        putAway(entry);
    }

    function ago(entry) {
        const minutes = Math.floor((now - entry.time) / 60000);
        const day = date => Qt.formatDate(date, "yyyyMMdd");
        return minutes < 1 ? "now" : minutes < 60 ? `${minutes} min`
            : Qt.formatDateTime(new Date(entry.time), day(now) === day(new Date(entry.time)) ? "HH:mm" : "ddd HH:mm");
    }

    SystemClock {
        id: clock
        enabled: root.showing.length > 0 || Commands.openPanel === "notifications"
        precision: SystemClock.Minutes
    }

    // ---- receiving

    LazyLoader {
        active: Config.notifications.enabled
        NotificationServer {
            keepOnReload: false
            persistenceSupported: true
            bodyMarkupSupported: true
            bodyHyperlinksSupported: true
            actionsSupported: true
            imageSupported: true
            inlineReplySupported: true
            onNotification: notification => root._receive(notification)
        }
    }

    function _rule(app, desktop) {
        for (const pattern in Config.notifications.apps) {
            if ([app, desktop].some(name => Config.matches(pattern, name)))
                return Config.notifications.apps[pattern];
        }
        return "";
    }

    // programs replace a notification of theirs by such a name
    function _group(notification) {
        const tag = notification.hints["x-canonical-private-synchronous"] ?? notification.hints["x-dunst-stack-tag"];
        return tag ? `${notification.appName} ${tag}` : "";
    }

    function _receive(notification) {
        if (_rule(notification.appName, notification.desktopEntry) === "hide")
            return;
        notification.tracked = true;
        const group = _group(notification);
        for (const same of entries.filter(e => group !== "" && e.live && _group(e.live) === group))
            remove(same);

        const entry = maker.createObject(null, { live: notification });
        _fill(entry);
        entries = [entry, ...entries];
        for (const old of entries.slice(100))
            remove(old);
        _present(entry);
    }

    function _again(entry) {
        if (!entry.live)
            return;
        _fill(entry);
        _present(entry);
    }

    function _fill(entry) {
        const from = entry.live;
        entry.app = from.appName || from.desktopEntry;
        entry.desktop = from.desktopEntry;
        entry.icon = from.appIcon;
        entry.image = from.image;
        entry.title = from.summary;
        entry.body = _plainer(from.body);
        entry.code = _codeIn(`${from.summary} ${from.body}`);
        entry.value = from.hints["value"] ?? -1;
        entry.urgent = from.urgency === NotificationUrgency.Critical || _rule(entry.app, entry.desktop) === "urgent";
        entry.lasting = !from.transient;
        const seconds = Config.notifications.timeout;
        entry.seconds = from.expireTimeout >= 0 ? from.expireTimeout / 1000
            : entry.urgent ? seconds.urgent : from.urgency === NotificationUrgency.Low ? seconds.low : seconds.normal;
        entry.time = Date.now();
    }

    // Pictures inside the text could come from anywhere on the internet.
    function _plainer(body) {
        return body.trim().replace(/<img[^>]*>/gi, "").replace(/\r?\n/g, "<br>");
    }

    function _codeIn(text) {
        if (!/code|passcode|\botp\b|\bpin\b|verif|2fa|log ?in|sign ?in|κωδικ/i.test(text))
            return "";
        const found = text.match(/(?:^|[\s:>"'(])(?:[A-Z]{1,3}-)?(\d{3}[ -]\d{3}|\d{4,8})(?=$|[\s.,;:<"')])/);
        return found ? found[1].replace(/[ -]/, "") : "";
    }

    function _present(entry) {
        const rule = _rule(entry.app, entry.desktop);
        const quiet = DoNotDisturb.on || Config.notifications.quiet_while_sharing && ScreenShare.on
            || Config.notifications.quiet_in_fullscreen && Compositor.isFullscreen(Monitors.active);
        const reading = Commands.openPanel === "notifications";
        const held = Silence.on || quiet && !entry.urgent;
        entry.seen = reading;
        entry.showing = !reading && !held && rule !== "list";
        entry.fresh = entry.showing;
        if (entry.showing) {
            monitor = Monitors.active;
            // again from the start, if it was already there
            for (const timer of [entry._leave, entry._age]) {
                if (timer.running)
                    timer.restart();
            }
        } else if (!entry.lasting) {
            remove(entry);
        }
        if (!held && rule !== "silent" && rule !== "list")
            _ring(entry, rule);
        save.restart();
    }

    function _ring(entry, rule) {
        const sound = Config.notifications.sound;
        const level = entry.urgent ? "urgent" : entry.live?.urgency === NotificationUrgency.Low ? "low" : "normal";
        const file = rule === "sound" && sound[level] === "none" ? "default" : sound[level];
        if (file === "none" || entry.live?.hints["suppress-sound"])
            return;
        Quickshell.execDetached(["timeout", "30", "pw-play", "--volume", String(Math.pow(sound.volume / 100, 3)),
            "-P", `{ node.name = ${soundName}, media.role = Notification, state.restore-props = false }`,
            file === "default" ? Quickshell.shellPath("sounds/notification.ogg") : file.replace(/^~/, Quickshell.env("HOME"))]);
    }

    function _remove(entry) {
        entry.showing = false;
        entries = entries.filter(e => e !== entry);
        removed(entry);
        save.restart();
    }

    // ---- keeping

    readonly property var _kept: ["app", "desktop", "icon", "image", "title", "body", "code", "urgent", "time", "seen"]

    FileView {
        id: file
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/hem-notifications.json"
        blockLoading: true
        printErrors: false
    }
    Timer {
        id: save
        interval: 300
        onTriggered: file.setText(JSON.stringify({
            do_not_disturb: DoNotDisturb.on,
            entries: root.entries.filter(e => e.lasting).map(e => {
                const kept = Object.assign({}, ...root._kept.map(key => ({ [key]: e[key] })));
                // a picture the program sent itself is gone with hem
                if (/^image:/.test(kept.image) && !kept.image.startsWith("image://icon/"))
                    kept.image = "";
                return kept;
            })
        }))
    }
    Connections {
        target: DoNotDisturb
        function onChanged() { save.restart(); }
    }
    Component.onCompleted: {
        let before;
        try {
            before = JSON.parse(file.text());
        } catch (e) {
            return;     // the first start
        }
        DoNotDisturb.on = before.do_not_disturb;
        entries = [...entries, ...before.entries.map(e => maker.createObject(null, e))];
    }
}

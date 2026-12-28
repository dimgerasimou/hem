// SPDX-License-Identifier: GPL-3.0-or-later
// The timers. They go on when hem or the computer starts again.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.plugins
import qs.services
import "duration.js" as Duration

Singleton {
    id: root

    property var entries: []            // the next one to ring first
    readonly property var ringing: entries.filter(e => e.ringing)
    readonly property var next: ringing[0] ?? entries.find(e => !e.paused) ?? entries[0] ?? null
    property double now: Date.now()

    component Entry: QtObject {
        property string name
        property int seconds            // how long it was set for
        property string at              // or until when
        property double ends
        property double left: -1        // milliseconds, while it is paused
        property bool ringing: false
        property var notice: null       // what shows while it rings
        readonly property bool paused: left >= 0
        readonly property int remaining: Math.max(0, Math.ceil((paused ? left : ends - root.now) / 1000))
    }
    Component {
        id: maker
        Entry {}
    }

    function parse(text, loose) {
        return Duration.parse(text, loose, Date.now());
    }
    // "10 minutes" or "14:30"
    function goal(timer) {
        return timer.at || Duration.words(timer.seconds);
    }
    function brief(timer) {
        return timer.at || Duration.brief(timer.seconds);
    }
    function clock(seconds) {
        return Duration.clock(seconds);
    }
    function title(entry) {
        return entry.name || `${brief(entry)} timer`;
    }

    // one from parse()
    function start(timer) {
        entries = [...entries, maker.createObject(null, Object.assign({ ends: Date.now() + timer.seconds * 1000 }, timer))];
        _changed();
    }

    function pause(entry, yes) {
        if (entry.ringing || entry.paused === yes)
            return;
        if (yes) {
            entry.left = entry.ends - Date.now();
        } else {
            entry.ends = Date.now() + entry.left;
            entry.left = -1;
        }
        _changed();
    }

    function snooze(entry) {
        entry.ends = Date.now() + Plugins.options.timers.snooze * 60000;
        _quiet(entry);
        _changed();
    }

    function remove(entry) {
        if (!entries.includes(entry))
            return;
        entries = entries.filter(e => e !== entry);
        _quiet(entry);
        _changed();
    }

    function _quiet(entry) {
        entry.ringing = false;
        const notice = entry.notice;
        entry.notice = null;
        if (notice)
            Notifications.remove(notice);
    }

    function _changed() {
        now = Date.now();
        entries = entries.slice().sort((a, b) => a.paused - b.paused || a.ends - b.ends);
        file.setText(JSON.stringify(entries.map(e => ({ name: e.name, seconds: e.seconds, at: e.at, ends: e.ends, left: e.left }))));
        _look();
    }

    // Rings what is over, and looks again when the next second of one is over.
    function _look() {
        now = Date.now();
        for (const entry of entries.filter(e => !e.paused && !e.ringing && e.ends <= now))
            _ring(entry);
        const waits = entries.filter(e => !e.paused && !e.ringing).map(e => (e.ends - now) % 1000 || 1000);
        if (waits.length > 0) {
            tick.interval = Math.ceil(Math.min(...waits));
            tick.restart();
        } else {
            tick.stop();
        }
    }
    Timer {
        id: tick
        onTriggered: root._look()
    }

    function _ring(entry) {
        const late = now - entry.ends > 60000;      // the computer was off or asleep
        entry.ringing = true;
        entry.notice = Notifications.post({
            app: "Timer",
            symbol: "timer",
            title: entry.name || "Time is up",
            body: late ? `It was over at ${Qt.formatDateTime(new Date(entry.ends), "HH:mm")}` : `Set for ${goal(entry)}`,
            own: [
                { identifier: "stop", text: "Stop", invoke: () => root.remove(entry) },
                { identifier: "snooze", text: `${Plugins.options.timers.snooze} more min`, invoke: () => root.snooze(entry) }
            ]
        });
        sounding = Plugins.options.timers.ring > 0;
        if (sounding)
            enough.restart();
    }

    Connections {
        target: Notifications
        function onRemoved(notice) {
            const entry = root.entries.find(e => e.notice === notice);
            if (entry)
                root.remove(entry);
        }
    }

    // ---- the sound

    property bool sounding: false
    readonly property bool _loud: sounding && ringing.length > 0
        && !(Plugins.options.timers.muted === "silent" && Audio.output.muted)
    on_LoudChanged: _alsoSpeakers = false
    Timer {
        id: enough
        interval: Plugins.options.timers.ring * 60000
        onTriggered: root.sounding = false
    }

    readonly property bool _headphones: /head(phone|set)|earbud|bluez/i.test(`${Audio.output.node?.name} ${Audio.output.node?.description}`)
    property bool _alsoSpeakers: false
    Timer {
        interval: Plugins.options.timers.speakers_after * 1000
        running: root._loud && root._headphones && interval > 0
        onTriggered: root._alsoSpeakers = true
    }
    Ringer {
        node: Audio.output.node
        on: root._loud
    }
    Ringer {
        node: Audio.outputs.find(n => n !== Audio.output.node && /speaker/i.test(n.name)) ?? null
        on: root._loud && root._alsoSpeakers
    }

    // ---- keeping

    FileView {
        id: file
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/hem/timers.json"
        blockLoading: true
        printErrors: false
    }
    Component.onCompleted: {
        try {
            entries = JSON.parse(file.text()).map(e => maker.createObject(null, e));
        } catch (e) {
            return;     // there were none
        }
        Qt.callLater(_look);
    }
}

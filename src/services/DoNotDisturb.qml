// SPDX-License-Identifier: GPL-3.0-or-later
// Do not disturb and how many notifications there are, which swaync keeps.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool on: false
    property int notifications: 0
    signal changed()

    property bool _known: false

    function set(to) {
        Quickshell.execDetached(["swaync-client", to ? "-dn" : "-df", "-sw"]);
    }

    // prints a line of JSON now and after every change
    Process {
        id: process
        property bool found
        running: true
        command: ["swaync-client", "-s"]
        onStarted: found = true
        stdout: SplitParser {
            onRead: line => {
                let now;
                try {
                    now = JSON.parse(line);
                } catch (e) {
                    return;
                }
                if (typeof now?.dnd !== "boolean")
                    return;
                const different = root._known && now.dnd !== root.on;
                root._known = true;
                root.on = now.dnd;
                root.notifications = now.count ?? 0;
                if (different)
                    root.changed();
            }
        }
        onRunningChanged: if (!running && found) again.start()
    }

    Timer {
        id: again
        interval: 5000
        onTriggered: process.running = true
    }
}

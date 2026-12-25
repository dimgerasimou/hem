// SPDX-License-Identifier: GPL-3.0-or-later
// Keeps the computer awake: no dimming, locking or sleep from being idle.
// It ends when hem does.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool on: false
    signal changed()
    signal failed()

    function set(to) {
        if (to === on)
            return;
        on = to;
        process.running = to;
        changed();
    }

    Process {
        id: process
        command: ["systemd-inhibit", "--what=idle", "--who=hem", "--why=Caffeine is on", "sleep", "infinity"]
        onRunningChanged: {
            if (running || !root.on)
                return;
            root.on = false;
            root.failed();
        }
    }
}

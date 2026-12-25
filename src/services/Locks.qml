// SPDX-License-Identifier: GPL-3.0-or-later
// Caps, Num and Scroll Lock, from the keyboard's lights. Nothing announces a
// change, so key binds for these keys call refresh().
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var on: ({})       // { caps, num, scroll }
    signal changed(lock: string, on: bool)

    property bool _again: false

    function refresh() {
        light.restart();
    }

    // the lights follow the key a moment later
    Timer {
        id: light
        interval: 40
        onTriggered: {
            if (process.running)
                root._again = true;
            else
                process.running = true;
        }
    }

    Process {
        id: process
        running: true
        command: [Quickshell.shellPath("scripts/locks")]
        stdout: StdioCollector {
            onStreamFinished: {
                const now = {};
                for (const word of text.trim().split(/\s+/)) {
                    const [lock, value] = word.split("=");
                    if (value !== undefined)
                        now[lock] = value === "1";
                }
                const before = root.on;
                root.on = now;
                for (const lock in now)
                    if (lock in before && before[lock] !== now[lock])
                        root.changed(lock, now[lock]);
            }
        }
        onRunningChanged: {
            if (running || !root._again)
                return;
            root._again = false;
            light.restart();
        }
    }
}

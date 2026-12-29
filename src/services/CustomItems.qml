// SPDX-License-Identifier: GPL-3.0-or-later
// Runs the commands of the user's own items, once for all monitors.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

Singleton {
    id: root

    // by name: { text, icon, color, on }, from the last line
    property var said: ({})

    // false if there is no such item on the bar or in the quick settings
    function refresh(name) {
        const runner = runners.instances.find(r => r.modelData === name);
        runner?.start();
        return !!runner;
    }

    function _say(name, line) {
        let what = { text: line.trim() };
        if (what.text.startsWith("{")) {
            try {
                what = JSON.parse(what.text);
            } catch (e) {
                // then it is only a text
            }
        }
        said = Object.assign({}, said, { [name]: what });
    }

    Variants {
        id: runners
        model: Config.customItems
        Scope {
            id: runner
            required property string modelData
            readonly property var options: Config.bar.custom[modelData] ?? {}
            readonly property string command: options.command ?? ""
            readonly property real every: options.every ?? 0
            property bool again: false
            property bool quiet: true       // it said nothing yet

            onCommandChanged: start()
            onEveryChanged: if (!process.running) start()
            Component.onCompleted: start()

            function start() {
                next.stop();
                if (process.running) {
                    again = true;
                    process.running = false;
                } else if (command !== "") {
                    quiet = true;
                    process.command = ["sh", "-c", command];
                    process.running = true;
                }
            }

            Process {
                id: process
                stdout: SplitParser {
                    onRead: line => {
                        runner.quiet = false;
                        root._say(runner.modelData, line);
                    }
                }
                stderr: SplitParser {
                    onRead: line => console.warn(`custom.${runner.modelData}: ${line}`)
                }
                onExited: {
                    if (runner.again) {
                        runner.again = false;
                        Qt.callLater(runner.start);
                        return;
                    }
                    if (runner.quiet)
                        root._say(runner.modelData, "");
                    if (runner.every > 0)
                        next.restart();
                }
            }
            Timer {
                id: next
                interval: runner.every * 1000
                onTriggered: runner.start()
            }
        }
    }
}

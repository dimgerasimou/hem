// SPDX-License-Identifier: GPL-3.0-or-later
// Packages that can be updated, and whether the kernel in use is still
// installed.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.plugins
import qs.services

Singleton {
    id: root

    property var packages: []       // { name, from, to, aur }
    property bool needsRestart: false
    property bool failed: false
    property var checked: null      // when
    readonly property alias checking: process.running

    readonly property var _options: Plugins.options.updates
    on_OptionsChanged: later.restart()

    function check() {
        process.running = true;
    }

    function install() {
        Compositor.run(_options.install);
    }

    Process {
        id: process
        command: ["sh", "-c", root._options.check.map(c => `echo "from ${/-Qua\b/.test(c) ? "aur" : ""}"; ${c}`).join("\n") + `
            [ -d "/usr/lib/modules/$(uname -r)" ] || echo restart`]
        stdout: StdioCollector { id: found }
        stderr: StdioCollector { id: errors }
        onExited: {
            const lines = found.text.trim().split("\n");
            const packages = [];
            let aur = false;
            for (const line of lines) {
                const found = line.match(/^(\S+) (\S+) -> (\S+)/);
                if (found)
                    packages.push({ name: found[1], from: found[2], to: found[3], aur });
                else if (line.startsWith("from "))
                    aur = line === "from aur";
            }
            root.needsRestart = lines.includes("restart");
            // without a connection, keep what was known and try again soon
            root.failed = packages.length === 0 && errors.text.trim() !== "";
            if (!root.failed) {
                root.packages = packages;
                root.checked = new Date();
            }
            next.interval = (root.failed ? 2 : root._options.every) * 60000;
            next.restart();
        }
    }

    Timer {
        id: next
        onTriggered: root.check()
    }

    // pacman writes there while it works, so wait until it is done
    Timer {
        id: later
        interval: 5000
        running: true
        onTriggered: root.check()
    }
    FileView {
        path: "/var/log/pacman.log"
        preload: false
        printErrors: false
        watchChanges: true
        onFileChanged: later.restart()
    }
}

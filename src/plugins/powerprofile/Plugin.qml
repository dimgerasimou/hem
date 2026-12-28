// SPDX-License-Identifier: GPL-3.0-or-later
// The power profiles of powerprofile.

import Quickshell.Io
import qs.plugins
import qs.services

Plugin {
    id: root

    property var all: []

    profiles: PluginProfiles {
        id: made
        works: used !== ""
        names: {
            const chosen = Array.from(Plugins.options.powerprofile.profiles);
            return chosen.length > 0 ? chosen : root.all;
        }
        // outside of hem, as it can take a while
        function use(name) { Compositor.run(`powerprofile set '${name}'`); }
    }

    FileView {
        path: "/run/powerprofile/last"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: made.used = text().trim() || made.used     // empty while it is being written
    }
    Process {
        running: true
        command: ["sh", "-c", "powerprofile list 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: root.all = text.split("\n").map(l => l.trim()).filter(l => l) }
    }
}

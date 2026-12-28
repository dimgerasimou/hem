// SPDX-License-Identifier: GPL-3.0-or-later
// The power profiles of power-profiles-daemon, or of what stands in for it, such
// as tuned-ppd.

import Quickshell.Io
import Quickshell.Services.UPower
import qs.plugins

Plugin {
    id: root

    property bool running: false

    profiles: PluginProfiles {
        readonly property var all: ["Power saver", "Balanced", "Performance"]
        works: root.running
        names: !works ? [] : all.slice(0, PowerProfiles.hasPerformanceProfile ? 3 : 2)
        used: !works ? "" : all[PowerProfiles.profile]
        function use(name) { PowerProfiles.profile = all.indexOf(name); }
    }

    // asking the daemon itself would start it, also if another program is in charge
    Process {
        running: true
        command: ["sh", "-c", "busctl --system call org.freedesktop.DBus / org.freedesktop.DBus "
            + "NameHasOwner s org.freedesktop.UPower.PowerProfiles 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: root.running = text.trim() === "b true" }
    }
}

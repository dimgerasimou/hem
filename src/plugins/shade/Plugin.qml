// SPDX-License-Identifier: GPL-3.0-or-later
// The brightness of every monitor and the keyboard, through shade.

import Quickshell.Io
import qs.plugins

Plugin {
    id: root

    property bool installed: false

    brightness: PluginBrightness {
        works: root.installed
        function read(monitor) { return ["shade", "get", monitor]; }
        function change(monitor, action, amount) { return ["shade", action, amount, monitor]; }
    }

    Process {
        running: true
        command: ["sh", "-c", "command -v shade"]
        onExited: code => root.installed = code === 0
    }
}

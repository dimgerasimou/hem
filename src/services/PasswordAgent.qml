// SPDX-License-Identifier: GPL-3.0-or-later
// Keeps hem-password running, which polkit asks for passwords. That starts
// password.qml for each request, so no password ever comes through here.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.common
import qs.config

Singleton {
    id: root

    readonly property string problem: !Config.password.enabled || agent.registered || starting.running ? ""
        : "password.toml: polkit refused hem. If another program asks for passwords, stop it and restart hem"

    // ready before the prompt opens
    readonly property string _entrance: Placement.entrance({
        position: Config.password.position, appear: Config.password.appear, orientation: "horizontal"
    })
    on_EntranceChanged: _animate()
    Component.onCompleted: _animate()
    function _animate() {
        Compositor.animate("hem-password", "fade");
        Compositor.animate("hem-password-card", _entrance);
    }

    Process {
        id: agent
        property bool registered: false
        running: Config.password.enabled
        command: [(Quickshell.env("HEM_LIB") || "/usr/lib/hem") + "/hem-password",
            "quickshell", "-p", Quickshell.shellPath("password.qml")]
        stdout: SplitParser { onRead: agent.registered = true }
        stderr: SplitParser { onRead: line => console.warn(line) }
        onExited: {
            // start it again, unless polkit refused it
            if (registered)
                running = Qt.binding(() => Config.password.enabled);
            registered = false;
        }
    }
    Timer {
        id: starting
        running: Config.password.enabled
        interval: 3000
    }
}

// SPDX-License-Identifier: GPL-3.0-or-later
// Keeps hem-password running, which polkit asks for passwords. That starts
// Prompt.qml for each request, as a program of its own, so no password ever comes
// through here.

import QtQuick
import Quickshell
import Quickshell.Io
import qs.common
import qs.plugins
import qs.services

Scope {
    id: root

    readonly property string problem: agent.registered || starting.running ? ""
        : "password: polkit refused hem. If another program asks for passwords, stop it and restart hem"

    // ready before the prompt opens
    readonly property string _entrance: Placement.entrance({
        position: Plugins.options.password.position, appear: Plugins.options.password.appear, orientation: "horizontal"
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
        running: true
        environment: ({ HEM_PROGRAM: `${Plugins.folders.password}/Prompt.qml` })
        command: [(Quickshell.env("HEM_LIB") || "/usr/lib/hem") + "/hem-password",
            "quickshell", "-p", Quickshell.shellPath("program.qml")]
        stdout: SplitParser { onRead: agent.registered = true }
        stderr: SplitParser { onRead: line => console.warn(line) }
        onExited: {
            // start it again, unless polkit refused it
            running = registered;
            registered = false;
        }
    }
    Timer {
        id: starting
        running: true
        interval: 3000
    }
}

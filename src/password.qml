// SPDX-License-Identifier: GPL-3.0-or-later
// The prompt for a password. hem-password starts it for each request, as a
// program of its own.

import QtQuick
import Quickshell
import qs.password
import qs.services

ShellRoot {
    Component.onCompleted: Quickshell.watchFiles = false

    Password {}
    Connections {
        target: Authentication
        function onEnded() { quit.start(); }
    }
    // when it has gone away
    Timer {
        id: quit
        interval: 500
        onTriggered: Qt.quit()
    }
}

// SPDX-License-Identifier: GPL-3.0-or-later
// The program that asks, which goes on until the prompt has gone away.

import QtQuick

Password {
    Connections {
        target: Authentication
        function onEnded() { quit.start(); }
    }
    Timer {
        id: quit
        interval: 500
        onTriggered: Qt.quit()
    }
}

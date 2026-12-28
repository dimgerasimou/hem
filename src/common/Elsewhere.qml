// SPDX-License-Identifier: GPL-3.0-or-later
// All of a monitor behind what is open, to close it with a click there. It never
// changes, so it costs nothing.

import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: elsewhere

    signal clicked()

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "hem-panel-elsewhere"
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: elsewhere.clicked()
    }
}

// SPDX-License-Identifier: GPL-3.0-or-later
// A monitor that stands still, to choose a part of it and draw on that.

import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: window

    required property var shot

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "hem-screenshot"
    WlrLayershell.keyboardFocus: shot.monitor === screen.name ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    ShotBoard {
        anchors.fill: parent
        shot: window.shot
        screen: window.screen
        ratio: window.devicePixelRatio
    }
}

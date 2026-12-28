// SPDX-License-Identifier: GPL-3.0-or-later
// The power menu on one monitor: the dimmed screen, and above it the buttons if
// it is the monitor in use. They are two windows because Hyprland blurs all of
// a window while it closes, not only the part that was blurred.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.plugins

Scope {
    id: root

    required property var menu
    required property var screen
    readonly property bool dock: Plugins.options.power.style === "dock"

    PanelWindow {
        id: dim
        screen: root.screen
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: Qt.alpha(Config.theme.background, root.dock ? Plugins.options.power.dim / 2 : Plugins.options.power.dim)
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "hem-power"
        BackgroundEffect.blurRegion: Config.hem.blur && !root.dock ? whole : null

        Region {
            id: whole
            item: area
        }
        MouseArea {
            id: area
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: root.menu.open = false
        }
    }

    // after the other window, to be above it
    LazyLoader {
        active: root.screen.name === root.menu.monitor && dim.backingWindowVisible
        PowerWindow {
            screen: root.screen
            menu: root.menu
        }
    }
}

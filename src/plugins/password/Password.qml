// SPDX-License-Identifier: GPL-3.0-or-later
// The prompt for the password: it dims every monitor and asks on the one in
// use. These are two windows, as Hyprland blurs all of a window while it closes.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.plugins
import qs.services

Scope {
    id: root

    // The one in use when it opened. A program that just started doesn't know it
    // at once.
    property string monitor
    readonly property string _active: Compositor.activeMonitor
    on_ActiveChanged: monitor = monitor || _active
    Timer {
        running: root.monitor === ""
        interval: 500
        onTriggered: root.monitor = Monitors.active
    }

    Variants {
        model: Authentication.asking ? Quickshell.screens : []
        Scope {
            id: place
            required property var modelData

            PanelWindow {
                id: dim
                screen: place.modelData
                anchors {
                    top: true
                    bottom: true
                    left: true
                    right: true
                }
                color: Qt.alpha(Config.theme.background, Plugins.options.password.dim)
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.namespace: "hem-password"
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.AllButtons
                }
            }
            // after the other window, to be above it
            LazyLoader {
                active: place.modelData.name === root.monitor && dim.backingWindowVisible
                PasswordCard { screen: place.modelData }
            }
        }
    }
}

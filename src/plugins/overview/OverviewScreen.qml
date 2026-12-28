// SPDX-License-Identifier: GPL-3.0-or-later
// The overview on one monitor: the dimmed screen, and above it the tags. They
// are two windows because Hyprland blurs all of a window while it closes.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.plugins

Scope {
    id: root

    required property var overview
    required property var screen

    PanelWindow {
        id: dim
        screen: root.screen
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: Qt.alpha(Config.theme.background, Plugins.options.overview.dim)
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "hem-overview"
        BackgroundEffect.blurRegion: Config.hem.blur ? whole : null

        Region {
            id: whole
            item: area
        }
        Item {
            id: area
            anchors.fill: parent
        }
    }

    // after the other window, to be above it
    LazyLoader {
        active: dim.backingWindowVisible
        PanelWindow {
            screen: root.screen
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "hem-overview-tags"
            WlrLayershell.keyboardFocus: root.screen.name === root.overview.monitor
                ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            OverviewTags {
                anchors.fill: parent
                overview: root.overview
                screen: root.screen
            }
        }
    }
}

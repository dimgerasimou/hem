// SPDX-License-Identifier: GPL-3.0-or-later
// The notifications that show by themselves, in a corner of the screen, unless
// an island or a notch shows them.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.config
import qs.services

Scope {
    id: root

    required property var bar       // the Bar

    readonly property var options: Config.notifications
    readonly property string entrance: Placement.entrance({
        position: options.position, appear: options.appear, orientation: "vertical"
    })
    onEntranceChanged: Compositor.animate("hem-notifications", entrance)
    Component.onCompleted: Compositor.animate("hem-notifications", entrance)

    Variants {
        model: Quickshell.screens
        // It keeps one size, because the compositor can't resize it smoothly.
        PanelWindow {
            id: window
            required property var modelData
            readonly property var inBar: root.bar.noticesOn(modelData)
            readonly property bool below: Placement.at(root.options, "bottom")
            screen: modelData
            visible: stack.live

            anchors {
                top: !below
                bottom: below
                left: Placement.at(root.options, "left")
                right: Placement.at(root.options, "right")
            }
            margins {
                top: root.options.distance
                bottom: root.options.distance
                left: root.options.distance
                right: root.options.distance
            }
            implicitWidth: stack.wanted.width
            implicitHeight: Math.round(modelData.height * 0.75)
            color: "transparent"
            exclusionMode: ExclusionMode.Normal
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "hem-notifications"
            WlrLayershell.keyboardFocus: stack.typing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            mask: Region { item: stack }
            BackgroundEffect.blurRegion: Config.hem.blur ? blur : null
            Region {
                id: blur
                regions: stack.regions
            }

            NoticeStack {
                id: stack
                y: window.below ? window.height - height : 0
                width: wanted.width
                height: wanted.height
                glass: true
                upwards: window.below
                entries: Notifications.showing.filter(e => root.bar.showsNotice(window.modelData) && !window.inBar.includes(e))
            }
        }
    }
}

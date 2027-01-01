// SPDX-License-Identifier: GPL-3.0-or-later
// The popup on one monitor. It takes no clicks. The compositor moves or fades it
// in and out.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.config

PanelWindow {
    id: window

    required property var content

    // The size of the popup. The window keeps its own while it shows, because
    // the compositor can't resize it smoothly: it has room for any popup, but
    // none towards the edge it slides from, which would only be a longer way.
    readonly property size wanted: inside.wanted
    readonly property string entrance: Placement.entrance(Config.popup)
    readonly property int room: Math.max(inside.length, Config.px(660))
    property size _size
    onWantedChanged: resize()
    onRoomChanged: resize()
    onEntranceChanged: resize()
    onVisibleChanged: resize()

    function resize() {
        const roomy = ["left", "right"].includes(entrance) ? Qt.size(0, room) : Qt.size(room, 0);
        const now = visible ? _size : Qt.size(0, 0);
        _size = Qt.size(Math.max(wanted.width, roomy.width, now.width), Math.max(wanted.height, roomy.height, now.height));
    }

    anchors {
        top: Placement.at(Config.popup, "top")
        bottom: Placement.at(Config.popup, "bottom")
        left: Placement.at(Config.popup, "left")
        right: Placement.at(Config.popup, "right")
    }
    margins {
        top: Config.popup.distance
        bottom: Config.popup.distance
        left: Config.popup.distance
        right: Config.popup.distance
    }
    implicitWidth: _size.width
    implicitHeight: _size.height
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "hem-popup"
    BackgroundEffect.blurRegion: Config.hem.blur ? blur : null

    Region {
        id: blur
        item: card
        radius: card.radius
    }

    component Side: Spring {
        still: !window.visible
        stiffness: 320
    }
    Side {
        id: cardWidth
        target: window.wanted.width
    }
    Side {
        id: cardHeight
        target: window.wanted.height
    }

    Glass {
        id: card
        // from the edge it is at, or from the middle; whole pixels at rest
        x: Placement.at(Config.popup, "left") ? 0
            : Placement.at(Config.popup, "right") ? window.width - width
            : Math.round((window.width - cardWidth.target) / 2) + (cardWidth.target - width) / 2
        y: Placement.at(Config.popup, "top") ? 0
            : Placement.at(Config.popup, "bottom") ? window.height - height
            : Math.round((window.height - cardHeight.target) / 2) + (cardHeight.target - height) / 2
        width: cardWidth.value
        height: cardHeight.value
        radius: inside.style === "square" ? Config.px(28) : Math.min(width, height) / 2
        border.width: Config.popup.border ? Config.theme.border_width : 0
        clip: true

        PopupContent {
            id: inside
            anchors.fill: parent
            content: window.content
            live: window.visible
            style: Config.popup.style === "pill" && Placement.isVertical(Config.popup) && upright
                ? "vertical" : Config.popup.style
        }
    }
}

// SPDX-License-Identifier: GPL-3.0-or-later
// The bar as pills, as one piece in the center, or from end to end.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

BarBase {
    id: window

    readonly property int margin: look.margin ?? 0
    readonly property int corners: look.corners ?? 0

    anchors {
        top: position !== "bottom"
        bottom: position !== "top"
        left: position !== "right"
        right: position !== "left"
    }
    implicitWidth: distance + thickness + corners
    implicitHeight: distance + thickness + corners
    exclusiveZone: reserves ? room : 0
    mask: Region { item: clickable }
    wide: reserves
    // above what closes the panels, if that covers it
    WlrLayershell.layer: opening && !wide ? WlrLayer.Overlay : WlrLayer.Top
    BackgroundEffect.blurRegion: Config.hem.blur ? (style === "full" ? strip.region : pills) : null

    Region {
        id: pills
        regions: [...start.regions, ...middle.regions, ...end.regions]
    }

    BarPanels {
        id: panels
        bar: window
    }
    Connections {
        target: Commands
        function onPanel(name, monitor) {
            if (monitor === window.screen.name)
                panels.toggle(name, window.itemFor(name));
        }
    }

    Item {
        id: clickable
        // the room beside a single piece belongs to the windows, if they have it
        readonly property bool piece: window.style === "center" && !window.reserves
        readonly property real along: piece ? middle.along : 0
        readonly property real length: piece ? middle.length : window.length
        readonly property int reach: window.out ? window.room : window.line
        x: !window.vertical ? along : window.edgeFirst ? 0 : window.width - reach
        y: window.vertical ? along : window.edgeFirst ? 0 : window.height - reach
        width: window.vertical ? reach : length
        height: window.vertical ? length : reach
        // between the items
        MouseArea {
            anchors.fill: parent
            enabled: window.opening !== null
            acceptedButtons: Qt.AllButtons
            onPressed: window.opening.open = false
        }
    }

    BarStrip {
        id: strip
        bar: window
        visible: window.style === "full"
    }

    BarSide {
        id: start
        bar: window
        entries: window.look.left ?? []
        along: window.margin
    }
    BarSide {
        id: middle
        bar: window
        entries: window.look.items ?? window.look.center
        // whole pixels only at rest, or it would stutter; it glides the last half
        readonly property real centred: (window.length - length) / 2 - half
        property real half: (window.length - length) % 2 === 1 ? 0.5 : 0
        Behavior on half { NumberAnimation { duration: 200 } }
        // makes way for the ends
        along: Math.max(start.along + start.length + gap,
            Math.min(centred, end.along - gap - length))
        joined: window.style === "center"
    }
    BarSide {
        id: end
        bar: window
        entries: window.look.right ?? []
        along: window.length - window.margin - length
    }
}

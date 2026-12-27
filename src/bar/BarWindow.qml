// SPDX-License-Identifier: GPL-3.0-or-later
// The bar on one monitor. "Along" is the way it goes, from left to right or
// from top to bottom, and "across" is from its edge inwards.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.panels

PanelWindow {
    id: window

    readonly property string style: Config.bar.style
    readonly property string position: Config.bar.position
    readonly property var look: Config.bar[style]
    readonly property bool vertical: position === "left" || position === "right"

    readonly property int thickness: Config.px(look.height)
    readonly property int distance: look.distance ?? 0
    readonly property int margin: look.margin ?? 0
    readonly property int corners: look.corners ?? 0
    readonly property int padding: unit({ pills: 4, center: 5, full: 3 }[style])
    readonly property int itemSize: thickness - 2 * padding
    readonly property int length: vertical ? height : width
    readonly property real roundness: (look.roundness ?? 100) / 100
    readonly property color background: Qt.alpha(Config.theme.background, look.opacity < 0 ? Config.theme.opacity : look.opacity)
    // where the pills begin, going across
    readonly property int across: position === "top" || position === "left" ? distance : corners

    readonly property bool still: !settled || Config.bar.animation === "none"
    readonly property bool fluid: Config.bar.animation === "fluid"
    readonly property bool fades: Config.bar.animation === "fade"
    property bool settled: false    // it starts with everything in place

    property var items: ({})        // what is on it, by name
    property var panel: null        // the one that is open

    // a size that fits a pill 42 pixels high, for this one
    function unit(size) {
        return Math.round(size * thickness / 42);
    }

    anchors {
        top: position !== "bottom"
        bottom: position !== "top"
        left: position !== "right"
        right: position !== "left"
    }
    implicitWidth: distance + thickness + corners
    implicitHeight: distance + thickness + corners
    exclusiveZone: distance + thickness
    color: "transparent"
    WlrLayershell.namespace: "hem-bar"
    mask: Region { item: clickable }
    BackgroundEffect.blurRegion: Config.hem.blur ? (style === "full" ? strip.region : pills) : null

    Region {
        id: pills
        regions: [...start.regions, ...middle.regions, ...end.regions]
    }

    Timer {
        interval: 700
        running: window.visible
        onTriggered: window.settled = true
    }

    ContentPanel {
        bar: window
        name: "calendar"
        item: "clock"
        component: Component { CalendarPanel {} }
    }
    ContentPanel {
        bar: window
        name: "sound"
        item: "volume"
        component: Component { SoundPanel {} }
    }
    ContentPanel {
        bar: window
        name: "updates"
        item: "updates"
        component: Component { UpdatesPanel {} }
    }

    Item {
        id: clickable
        x: window.position === "right" ? window.corners : 0
        y: window.position === "bottom" ? window.corners : 0
        width: window.vertical ? window.exclusiveZone : window.width
        height: window.vertical ? window.height : window.exclusiveZone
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

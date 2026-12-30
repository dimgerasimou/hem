// SPDX-License-Identifier: GPL-3.0-or-later
// What every style of the bar shares, on one monitor. "Along" is the way it
// goes, from left to right or from top to bottom, and "across" is from its edge
// inwards.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

PanelWindow {
    id: base

    readonly property string style: Config.bar.style
    readonly property string position: Config.bar.position
    readonly property var look: Config.bar[style]
    readonly property bool vertical: position === "left" || position === "right"
    readonly property bool edgeFirst: position === "top" || position === "left"

    property int thickness: Config.px(look.height)
    property int distance: look.distance ?? 0
    readonly property int padding: unit({ pills: 4, center: 5, island: 5, notch: 5, full: 3 }[style])
    readonly property int itemSize: thickness - 2 * padding
    readonly property int length: vertical ? height : width
    readonly property int depth: vertical ? width : height
    readonly property real roundness: (look.roundness ?? 100) / 100
    readonly property color background: Qt.alpha(Config.theme.background, look.opacity < 0 ? Config.theme.opacity : look.opacity)
    // where the pills begin, going across
    readonly property real across: edgeFirst ? distance - away.value : depth - distance - thickness + away.value
    readonly property int room: distance + thickness
    property bool wide: true        // it has all of its edge of the screen
    property int offset: 0          // from the end of the screen to the window, going along

    readonly property bool still: !settled || Config.bar.animation === "none"
    readonly property bool fluid: Config.bar.animation === "fluid"
    readonly property bool fades: Config.bar.animation === "fade"
    property bool settled: false    // it starts with everything in place

    property var items: ({})        // what is on it, by name
    property var opening: null      // what is open, a BarOpening
    property var keeper: base       // the bar that has it, for one in several windows

    // The item a panel belongs to: the one under the mouse, if there are several.
    // Without one it opens where the last panel is.
    function itemFor(panel, all = [items]) {
        const there = [].concat(...Commands.panels[panel].map(name => all.map(i => i[name]))).filter(i => i?.present);
        return there.find(i => i.hovered) ?? there[0] ?? opening?.button ?? null;
    }

    // a size that fits a pill 42 pixels high, for this one
    function unit(size) {
        return Math.round(size * thickness / 42);
    }

    // ---- hiding: it moves over its edge, and a thin line there brings it back

    readonly property bool reserves: Config.bar.hide === "never"
    readonly property bool hides: Config.bar.hide === "always" || Config.bar.hide === "windows"
        && (Compositor.desks[screen.name]?.tags ?? []).some(t => t.selected && t.occupied)
    property bool busy: opening !== null
    property bool touched: false
    readonly property bool out: !hides || busy || touched
    readonly property alias away: away
    readonly property int line: 2

    BarSpring {
        id: away
        bar: base
        damping: 1
        target: base.out ? 0 : base.room + (base.look.corners ?? 0)
    }
    HoverHandler {
        id: mouse
        parent: base.contentItem
        onHoveredChanged: touch.restart()
    }
    Timer {
        id: touch
        // not when the mouse only passes by
        interval: mouse.hovered ? 100 : Config.bar.hide_after * 1000
        onTriggered: base.touched = mouse.hovered
    }

    color: "transparent"
    WlrLayershell.namespace: "hem-bar"

    Timer {
        interval: 700
        running: base.visible
        onTriggered: base.settled = true
    }
}

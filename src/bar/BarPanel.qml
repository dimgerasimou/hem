// SPDX-License-Identifier: GPL-3.0-or-later
// A window that opens next to the bar, by the item it belongs to. Escape closes
// it too.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.config

PanelWindow {
    id: panel

    required property var bar
    property alias open: opening.open
    property alias button: opening.button
    property real centre                // of the button, going along the bar
    default property alias content: inside.data
    required property size wanted       // of what is in it

    property int longest: Config.px(480)

    function toggle(at) {
        if (!open || button !== at) {
            const middle = at?.mapToItem(null, at.width / 2, at.height / 2) ?? Qt.point(bar.width / 2, bar.height / 2);
            centre = bar.offset + (bar.vertical ? middle.y : middle.x);
        }
        opening.toggle(at);
    }

    BarOpening {
        id: opening
        bar: panel.bar
    }

    // the window keeps one size, with room for whatever is in it
    readonly property int gap: Config.px(8)
    readonly property int begin: Math.max(0, Math.min(Math.round(centre - (bar.vertical ? height : width) / 2),
        bar.length + 2 * bar.offset - (bar.vertical ? height : width)))

    readonly property int beside: bar.reserves ? 0 : bar.room   // else the compositor does it

    screen: bar.screen
    visible: open
    anchors {
        top: bar.position !== "bottom"
        bottom: bar.position === "bottom"
        left: bar.position !== "right"
        right: bar.position === "right"
    }
    margins {
        left: bar.vertical ? beside : begin
        top: bar.vertical ? begin : beside
        right: beside
        bottom: beside
    }
    implicitWidth: longest
    implicitHeight: Math.min(Math.max(Config.px(800), Math.ceil((wanted.height + 2 * gap) / 400) * 400), bar.screen.height - (bar.vertical ? 0 : bar.room))
    color: "transparent"
    mask: Region { item: card }
    WlrLayershell.namespace: "hem-panel"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    BackgroundEffect.blurRegion: Config.hem.blur ? blur : null

    Region {
        id: blur
        item: card
        radius: card.radius
    }

    component Follow: BarSpring {
        bar: panel.bar
        still: bar.still || !panel.backingWindowVisible
        damping: 1
    }
    Follow {
        id: cardHeight
        target: panel.wanted.height
    }
    // it comes a little out of the bar
    BarSpring {
        id: arrival
        bar: panel.bar
        still: bar.still || !panel.backingWindowVisible
        target: panel.backingWindowVisible ? 0 : 1
        value: 1
    }

    Glass {
        id: card
        readonly property real away: panel.gap - arrival.value * Config.px(14)
        // next to the button, but not over the ends of the screen
        function along(length, room) {
            return Math.round(Math.max(panel.gap, Math.min(panel.centre - panel.begin - length / 2, room - length - panel.gap)));
        }
        x: panel.bar.position === "left" ? away : panel.bar.position === "right" ? panel.width - width - away
            : along(width, panel.width)
        y: panel.bar.position === "top" ? away : panel.bar.position === "bottom" ? panel.height - height - away
            : along(height, panel.height)
        width: panel.wanted.width
        height: cardHeight.value
        radius: Config.px(22)
        clip: true
        focus: true
        Keys.onEscapePressed: panel.open = false

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }
        Item {
            id: inside
            width: panel.wanted.width
            height: panel.wanted.height
        }
    }
}

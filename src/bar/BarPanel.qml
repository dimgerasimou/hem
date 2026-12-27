// SPDX-License-Identifier: GPL-3.0-or-later
// Something that opens next to the bar, by the item it belongs to. A click
// anywhere else, another monitor or Escape closes it.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.config
import qs.services

PanelWindow {
    id: panel

    required property var bar
    property bool open: false
    property Item button                // it opens next to this
    property real centre                // of the button, going along the bar
    default property alias content: inside.data
    required property size wanted       // of what is in it

    function toggle(at) {
        const same = open && button === at;
        if (!same) {
            button = at;
            const middle = at?.mapToItem(null, at.width / 2, at.height / 2) ?? Qt.point(bar.width / 2, bar.height / 2);
            centre = bar.vertical ? middle.y : middle.x;
        }
        open = !same;
    }

    onOpenChanged: {
        if (open) {
            if (bar.panel)
                bar.panel.open = false;
            bar.panel = panel;
        } else if (bar.panel === panel) {
            bar.panel = null;
        }
    }
    Connections {
        target: Compositor
        function onActiveMonitorChanged() {
            if (Compositor.activeMonitor !== panel.bar.screen.name)
                panel.open = false;
        }
    }

    // the window keeps one size, with room for whatever is in it
    readonly property int gap: Config.px(8)
    readonly property int begin: Math.max(0, Math.min(Math.round(centre - (bar.vertical ? height : width) / 2),
        bar.length - (bar.vertical ? height : width)))

    screen: bar.screen
    visible: open
    anchors {
        top: bar.position !== "bottom"
        bottom: bar.position === "bottom"
        left: bar.position !== "right"
        right: bar.position === "right"
    }
    margins {
        left: bar.vertical ? 0 : begin
        top: bar.vertical ? begin : 0
    }
    implicitWidth: Config.px(480)
    implicitHeight: Math.min(Config.px(800), bar.screen.height - (bar.vertical ? 0 : bar.exclusiveZone))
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

    // everywhere but the bar and the panel; it never changes, so it costs nothing
    readonly property PanelWindow elsewhere: PanelWindow {
        screen: panel.bar.screen
        visible: panel.open
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "transparent"
        WlrLayershell.namespace: "hem-panel-elsewhere"
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: panel.open = false
        }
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

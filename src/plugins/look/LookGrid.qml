// SPDX-License-Identifier: GPL-3.0-or-later
// Tiles in columns that scroll sideways, with a ring that moves to the one in
// use. The next column looks out of the panel's edge.

import QtQuick
import qs.common
import qs.config

Item {
    id: root

    required property var entries
    required property int columns       // that fit at once
    required property int rows
    required property real tileHeight
    required property int used
    property int focused: -1            // the one the keys are at
    property bool keys: false           // used last, so the mouse marks nothing
    property bool inPage: false         // which scrolls with a mouse wheel itself
    property bool still: true           // until one is picked
    property alias delegate: grid.delegate
    signal picked(index: int)

    readonly property alias count: grid.count
    readonly property int lines: Math.max(1, Math.min(rows, Math.ceil(count / columns)))
    readonly property int gap: Config.px(8)
    readonly property int tileWidth: Math.floor((width - (columns - 1) * gap) / columns)
    readonly property real corner: Config.px(12)
    readonly property int line: 2 * Math.max(1, Math.round(Config.px(3) / 2))
    readonly property int edge: Config.px(16) - Config.theme.border_width      // of the panel
    readonly property bool more: Math.ceil(count / lines) > columns

    height: lines * grid.cellHeight - gap + (more ? bar.height + gap : 0)

    function begin(at = used) {
        still = true;
        scroll.settle();
        grid.contentX = _reach(at, 0);
    }

    // where to scroll to for it to be in sight
    function _reach(index, from) {
        const left = Math.floor(Math.max(0, index) / lines) * grid.cellWidth;
        return _within(Math.max(left + tileWidth - width, Math.min(left, from + grid.leftMargin)) - grid.leftMargin);
    }
    function _within(x) {
        return Math.max(-grid.leftMargin, Math.min(Math.max(0, grid.contentWidth - gap - width) - grid.leftMargin, x));
    }

    // a higher stiffness gets there faster
    function _go(to, stiffness) {
        if (!scroll.running)
            scroll.value = grid.contentX;
        scroll.stiffness = stiffness;
        scroll.target = _within(to);
    }
    readonly property real _going: scroll.running ? scroll.target : grid.contentX
    function show(index) {
        _go(_reach(index, _going), 700);
    }

    function pick(index) {
        still = Config.bar.animation === "none";
        picked(index);
    }

    Spring {
        id: scroll
        still: Config.bar.animation === "none"
        onValueChanged: if (running || still) grid.contentX = value
    }

    GridView {
        id: grid
        x: -root.edge
        width: root.width + 2 * root.edge
        height: root.lines * cellHeight
        leftMargin: root.edge
        rightMargin: root.edge - root.gap
        model: root.entries.length
        flow: GridView.FlowTopToBottom
        cellWidth: root.tileWidth + root.gap
        cellHeight: root.tileHeight + root.gap
        clip: true
        interactive: root.more
        // the next ones are ready before they come into sight
        cacheBuffer: 2 * width
        boundsBehavior: Flickable.StopAtBounds
        onMovementStarted: scroll.settle()

        component Follow: Spring {
            still: root.still || Config.bar.animation === "fade"
            stiffness: Config.bar.animation === "fluid" ? 380 : 700
            damping: Config.bar.animation === "fluid" ? 0.75 : 1
        }
        Follow {
            id: along
            target: Math.floor(Math.max(0, root.used) / root.lines) * grid.cellWidth
        }
        Follow {
            id: down
            target: Math.max(0, root.used) % root.lines * grid.cellHeight
        }
        Rectangle {
            parent: grid.contentItem
            z: 2
            visible: root.used >= 0 && root.count > 0
            x: along.value
            y: down.value
            width: root.tileWidth
            height: root.tileHeight
            radius: root.corner
            color: "transparent"
            border.color: Config.theme.accent
            border.width: root.line
        }
    }

    // A mouse wheel goes one column at a time. A touchpad goes with the fingers,
    // rolls on when they leave, and stops at a column.
    MouseArea {
        id: wheel
        anchors.fill: grid
        enabled: root.more
        acceptedButtons: Qt.NoButton
        property real speed: 0          // of the fingers, in pixels per second
        property double last: 0

        onWheel: event => {
            const fingers = event.pixelDelta;
            if (root.inPage && !(event.modifiers & Qt.ShiftModifier) && Math.abs(event.angleDelta.y) >= Math.abs(event.angleDelta.x)) {
                event.accepted = false;
                return;
            }
            const by = Math.abs(fingers.x) > Math.abs(fingers.y) ? fingers.x : fingers.y;
            const notches = by !== 0 ? 0 : (event.angleDelta.y || event.angleDelta.x) / 120;
            if (by === 0 && notches === 0)
                return;
            const now = Date.now();
            const time = Math.max(4, now - last) / 1000;
            if (by !== 0) {
                speed = time > 0.1 ? 0 : speed + 0.4 * (-1.5 * by / time - speed);
                root._go(root._going - 1.5 * by, 2000);
            } else {
                speed = 0;
                root._go(root._going - notches * grid.cellWidth, 550);
            }
            last = now;
            left.interval = by !== 0 ? 60 : 300;
            left.restart();
        }
        Timer {
            id: left
            onTriggered: {
                const to = root._going + wheel.speed * 0.2;
                const column = Math.round((to + grid.leftMargin) / grid.cellWidth) * grid.cellWidth - grid.leftMargin;
                root._go(column, Math.abs(wheel.speed) > 300 ? 120 : 400);
            }
        }
    }

    component Arrow: Rectangle {
        id: arrow
        property int way
        readonly property bool useful: root._within(root._going + way * 10) !== root._going
        anchors.verticalCenter: grid.verticalCenter
        visible: root.inPage && root.more && useful
        width: Config.px(38)
        height: width
        radius: width / 2
        color: Config.theme.background
        border.color: Qt.alpha(Config.theme.text, 0.3)
        border.width: 1
        scale: push.pressed ? 0.94 : push.containsMouse ? 1.06 : 1
        Behavior on scale { NumberAnimation { duration: 120 } }
        Icon {
            anchors.centerIn: parent
            name: arrow.way < 0 ? "chevron_left" : "chevron_right"
            font.pixelSize: Config.px(24)
        }
        MouseArea {
            id: push
            anchors.fill: parent
            hoverEnabled: true
            onClicked: root._go(root._going + arrow.way * (root.columns - 1) * grid.cellWidth, 300)
        }
    }
    Arrow {
        x: -width / 2
        way: -1
    }
    Arrow {
        x: root.width - width / 2
        way: 1
    }

    // where it is, when there is more of it
    Rectangle {
        id: bar
        visible: root.more
        y: root.height - height
        x: (root.width - width) / 2
        width: Config.px(64)
        height: Config.px(4)
        radius: height / 2
        color: Qt.alpha(Config.theme.text, 0.15)
        Rectangle {
            readonly property real hidden: Math.max(1, grid.contentWidth - root.gap - root.width)
            width: Math.max(parent.height * 2, parent.width * root.width / Math.max(1, root.width + hidden))
            height: parent.height
            radius: height / 2
            x: (parent.width - width) * Math.max(0, Math.min(1, (grid.contentX + grid.leftMargin) / hidden))
            color: Qt.alpha(Config.theme.text, 0.6)
        }
    }
}

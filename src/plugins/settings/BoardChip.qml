// SPDX-License-Identifier: GPL-3.0-or-later
// An item of the bar or a part of the quick settings, to drag to another place.

import QtQuick
import qs.common
import qs.config

Item {
    id: root

    required property var item          // as in Files.items or Files.parts
    property bool chosen: false
    property bool used: true
    property bool lifted: false
    property bool still: false
    property real toX
    property real toY
    signal picked
    signal moved(x: real, y: real, dx: real, dy: real)
    signal dropped
    signal canceled

    readonly property color ink: chosen ? Config.theme.background : Config.theme.text

    x: along.value
    y: down.value
    z: lifted ? 2 : along.running || down.running ? 1 : 0
    scale: lifted ? 1.06 : 1
    Behavior on scale { NumberAnimation { duration: 120 } }
    activeFocusOnTab: true
    Keys.onSpacePressed: picked()
    Keys.onReturnPressed: picked()

    Spring {
        id: along
        still: root.still
        target: root.toX
        damping: 0.85
    }
    Spring {
        id: down
        still: root.still
        target: root.toY
        damping: 0.85
    }

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.chosen ? Config.theme.accent
            : root.lifted ? Qt.tint(Qt.alpha(Config.theme.background, 1), Qt.alpha(Config.theme.text, 0.25))
            : Qt.alpha(Config.theme.text, mouse.containsMouse ? 0.24 : 0.13)
        border.color: Config.theme.text
        border.width: root.activeFocus ? 2 : 0
        opacity: root.lifted ? 0.92 : 1
    }
    Icon {
        x: Config.px(12)
        anchors.verticalCenter: parent.verticalCenter
        name: root.item.icon
        color: root.ink
        opacity: root.used || root.chosen ? 1 : 0.7
        font.pixelSize: Config.px(17)
    }
    Label {
        x: Config.px(36)
        anchors.verticalCenter: parent.verticalCenter
        text: root.item.title
        color: root.ink
        opacity: root.used || root.chosen ? 1 : 0.7
        font.pixelSize: Config.px(13)
    }

    MouseArea {
        id: mouse
        property point start
        property bool drags: false
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: drags ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        onPressed: event => {
            root.forceActiveFocus(Qt.MouseFocusReason);
            start = Qt.point(event.x, event.y);
            drags = false;
        }
        onPositionChanged: event => {
            if (!pressed)
                return;
            drags = drags || Math.abs(event.x - start.x) + Math.abs(event.y - start.y) > Config.px(6);
            if (!drags)
                return;
            const at = mapToItem(root.parent, event.x, event.y);
            root.moved(at.x, at.y, start.x, start.y);
        }
        onReleased: {
            if (drags)
                root.dropped();
            else
                root.picked();
            drags = false;
        }
        onCanceled: {
            drags = false;
            root.canceled();
        }
    }
}

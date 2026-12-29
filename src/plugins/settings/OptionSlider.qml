// SPDX-License-Identifier: GPL-3.0-or-later
// A number between two others, to drag or to type.

import QtQuick
import qs.common
import qs.config

OptionControl {
    id: root
    readonly property real least: option.schema.minimum
    readonly property real most: option.schema.maximum
    readonly property real step: option.schema.step ?? (option.schema.type === "integer" ? 1 : most - least <= 3 ? 0.05 : 0.1)
    property real dragged: NaN
    readonly property real shown: isNaN(dragged) ? value : dragged
    readonly property real part: Math.max(0, Math.min(1, (shown - least) / (most - least)))

    implicitWidth: Math.min(room, Config.px(266))
    implicitHeight: Config.px(38)
    activeFocusOnTab: true
    Keys.enabled: activeFocus       // not while typing
    Keys.onLeftPressed: go(value - step)
    Keys.onRightPressed: go(value + step)
    function go(to) {
        const near = Math.round(to / step) * step;
        set(Math.max(least, Math.min(most, Math.round(near * 100) / 100)));
    }

    Item {
        width: parent.width - number.width - Config.px(8)
        height: parent.height

        LevelBar {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            implicitHeight: Config.px(8)
            part: (knob.x + knob.width / 2) / parent.width
        }
        Rectangle {
            id: knob
            anchors.verticalCenter: parent.verticalCenter
            x: root.part * (parent.width - width)
            width: Config.px(20)
            height: width
            radius: width / 2
            scale: hand.pressed ? 1.15 : 1
            Behavior on scale { NumberAnimation { duration: 120 } }
            color: Config.theme.text
            border.color: Config.theme.accent
            border.width: root.activeFocus ? 4 : 0
        }
        MouseArea {
            id: hand
            anchors.fill: parent
            preventStealing: true
            function move(x) {
                const part = Math.max(0, Math.min(1, (x - knob.width / 2) / (width - knob.width)));
                root.dragged = Math.round((root.least + Math.round(part * (root.most - root.least) / root.step) * root.step) * 100) / 100;
                if (!often.running && !root.option.slow)
                    often.start();
            }
            onPressed: event => move(event.x)
            onPositionChanged: event => move(event.x)
            onReleased: {
                often.stop();
                root.set(root.dragged);
                root.dragged = NaN;
            }
        }
        // the file isn't written for every pixel
        Timer {
            id: often
            interval: 90
            onTriggered: root.set(root.dragged)
        }
    }
    SettingsField {
        id: number
        x: parent.width - width
        width: Config.px(60)
        centred: true
        text: String(root.shown)
        onAccepted: text => root.set(text.trim() === "" ? NaN : Number(text.replace(",", ".")))
        Keys.onUpPressed: root.go(root.value + root.step)
        Keys.onDownPressed: root.go(root.value - root.step)
    }
}

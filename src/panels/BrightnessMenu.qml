// SPDX-License-Identifier: GPL-3.0-or-later
// The brightness of every monitor and the keyboard, folded into a button when
// there are several.

import QtQuick
import Quickshell
import qs.common
import qs.config
import qs.services

Column {
    id: menu

    readonly property var all: [...Quickshell.screens.map(s => s.name), "kbd"]
    readonly property var known: all.filter(m => m in Brightness.levels)
    property bool unfolded: false

    spacing: Config.px(8)

    function reset() {
        unfolded = false;
        for (const monitor of all)
            Brightness.read(monitor);
    }

    MouseArea {
        id: button
        visible: menu.known.length > 1
        width: menu.width
        height: Config.px(42)
        hoverEnabled: true
        onClicked: menu.unfolded = !menu.unfolded

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: Qt.alpha(Config.theme.text, button.containsMouse ? 0.15 : 0.1)
            Behavior on color { ColorAnimation { duration: 150 } }
        }
        Icon {
            id: picture
            x: Config.px(14)
            anchors.verticalCenter: parent.verticalCenter
            name: "brightness"
            font.pixelSize: Config.px(20)
        }
        Label {
            anchors {
                left: picture.right
                leftMargin: Config.px(11)
                verticalCenter: parent.verticalCenter
            }
            text: "Brightness"
            font.pixelSize: Config.px(14)
        }
        Icon {
            anchors {
                right: parent.right
                rightMargin: Config.px(12)
                verticalCenter: parent.verticalCenter
            }
            name: "expand_more"
            font.pixelSize: Config.px(20)
            rotation: menu.unfolded ? 180 : 0
            Behavior on rotation { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        }
    }

    Repeater {
        model: ScriptModel { values: menu.known }
        PanelSlider {
            required property string modelData
            visible: menu.unfolded || menu.known.length === 1
            width: menu.width
            icon: modelData === "kbd" ? "keyboard" : "brightness"
            text: modelData === "kbd" ? "Keyboard" : Monitors.nameOf(modelData)
            value: Brightness.levels[modelData] ?? 0
            step: Config.controls.brightness.step
            onMoved: percent => Brightness.set(modelData, percent)
        }
    }
}

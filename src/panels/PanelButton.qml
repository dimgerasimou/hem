// SPDX-License-Identifier: GPL-3.0-or-later
// A button with an icon, a text or both.

import QtQuick
import qs.common
import qs.config

MouseArea {
    id: button

    property string icon
    property string text
    property bool chosen: false
    property bool centred: false
    property int longest: 10000         // the text, in pixels
    readonly property color ink: chosen ? Config.theme.background : Config.theme.text
    property alias picture: picture

    implicitWidth: text === "" ? implicitHeight : row.implicitWidth + Config.px(28)
    implicitHeight: Config.px(38)
    hoverEnabled: true
    scale: pressed ? 0.97 : 1
    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }

    Rectangle {
        anchors.fill: parent
        radius: Math.min(height / 2, Config.px(19))
        color: button.chosen ? Config.theme.accent : Qt.alpha(Config.theme.text, button.containsMouse ? 0.13 : 0)
        Behavior on color { ColorAnimation { duration: 150 } }
    }
    Row {
        id: row
        x: button.centred || button.text === "" ? (button.width - width) / 2 : Config.px(12)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Config.px(10)

        Icon {
            id: picture
            visible: name !== ""
            name: button.icon
            color: button.ink
            font.pixelSize: Config.px(20)
        }
        Label {
            visible: text !== ""
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, button.longest)
            text: button.text
            color: button.ink
            elide: Text.ElideRight
            font.pixelSize: Config.px(14)
        }
    }
}

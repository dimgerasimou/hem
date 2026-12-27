// SPDX-License-Identifier: GPL-3.0-or-later
// Something to turn on and off. If there is more to it, the arrow or a right
// click opens that.

import QtQuick
import qs.common
import qs.config

MouseArea {
    id: tile

    property string icon
    property string title
    property string text
    property bool on: false
    property bool more: false
    signal toggled()
    signal opened()

    readonly property color ink: on ? Config.theme.background : Config.theme.text

    implicitHeight: Config.px(58)
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    scale: pressed ? 0.97 : 1
    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
    onClicked: event => {
        if (more && (event.button === Qt.RightButton || arrow.visible && event.x > arrow.x))
            opened();
        else if (event.button === Qt.LeftButton)
            toggled();
    }

    Rectangle {
        anchors.fill: parent
        radius: Config.px(18)
        color: tile.on ? Config.theme.accent : Qt.alpha(Config.theme.text, tile.containsMouse ? 0.15 : 0.1)
        Behavior on color { ColorAnimation { duration: 180 } }
    }
    Icon {
        id: picture
        x: Config.px(14)
        anchors.verticalCenter: parent.verticalCenter
        name: tile.icon
        color: tile.ink
        font.pixelSize: Config.px(22)
    }
    Column {
        anchors {
            left: picture.right
            leftMargin: Config.px(11)
            right: arrow.visible ? arrow.left : parent.right
            rightMargin: arrow.visible ? 0 : Config.px(12)
            verticalCenter: parent.verticalCenter
        }
        Label {
            width: parent.width
            text: tile.title
            color: tile.ink
            elide: Text.ElideRight
            font.pixelSize: Config.px(14)
        }
        Label {
            width: parent.width
            text: tile.text
            color: tile.ink
            opacity: 0.75
            elide: Text.ElideRight
            font.pixelSize: Config.px(12)
            font.weight: Font.Medium
        }
    }
    Icon {
        id: arrow
        visible: tile.more
        anchors {
            right: parent.right
            verticalCenter: parent.verticalCenter
        }
        width: Config.px(34)
        name: "chevron_right"
        color: tile.ink
        font.pixelSize: Config.px(20)
    }
}

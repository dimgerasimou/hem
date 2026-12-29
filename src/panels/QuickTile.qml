// SPDX-License-Identifier: GPL-3.0-or-later
// Something to turn on and off, or only to click. If there is more to it, the
// arrow or a right click opens that.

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
    property bool small: false          // the icon above the name
    property bool bare: false           // only the icon
    signal toggled()
    signal opened()

    readonly property string style: Config.quick.style
    readonly property bool disc: style !== "tiles" && !bare     // the icon is on a round one, else all of it is filled
    readonly property int discSize: Config.px(style === "round" ? (small ? 52 : 44) : small ? 38 : 36)
    readonly property color ink: on && !disc ? Config.theme.background : Config.theme.text

    implicitHeight: Config.px(bare ? 42 : small ? ({ tiles: 76, round: 90, cards: 74 })[style] : style === "cards" ? 48 : 58)
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    scale: pressed ? 0.97 : 1
    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
    onClicked: event => {
        if (event.button === Qt.RightButton || arrow.visible && event.x > arrow.x)
            opened();
        else
            toggled();
    }

    component Fill: Rectangle {
        property real rest: 0.1         // how strong it is without the mouse
        color: tile.on ? Config.theme.accent : Qt.alpha(Config.theme.text, tile.containsMouse ? 0.17 : rest)
        Behavior on color { ColorAnimation { duration: 180 } }
    }
    Fill {
        visible: !tile.disc
        anchors.fill: parent
        radius: tile.style === "round" ? Math.min(width, height) / 2 : Math.min(height / 2, Config.px(18))
        rest: tile.style === "cards" ? 0 : 0.1
    }
    Item {
        id: face
        width: tile.disc ? tile.discSize : Config.px(22)
        height: width
        x: tile.bare || tile.small ? (tile.width - width) / 2 : Config.px(tile.disc ? 3 : 14)
        // a name of two lines doesn't lift it
        y: tile.small && !tile.bare ? Config.px(tile.disc ? 3 : 14) : (tile.height - height) / 2

        Fill {
            visible: tile.disc
            anchors.fill: parent
            radius: width / 2
        }
        Icon {
            anchors.centerIn: parent
            name: tile.icon
            color: tile.on ? Config.theme.background : Config.theme.text
            font.pixelSize: Config.px(tile.disc && tile.style === "cards" ? 20 : 22)
        }
    }
    Label {
        visible: tile.small && !tile.bare
        x: Config.px(3)
        y: face.y + face.height + Config.px(5)
        width: parent.width - 2 * x
        horizontalAlignment: Text.AlignHCenter
        text: tile.title
        color: tile.ink
        wrapMode: Text.Wrap
        maximumLineCount: 2
        elide: Text.ElideRight
        lineHeight: 0.9
        font.pixelSize: Config.px(12)
    }
    Column {
        visible: !tile.small && !tile.bare
        anchors {
            left: face.right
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
        visible: tile.more && !tile.small && !tile.bare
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

// SPDX-License-Identifier: GPL-3.0-or-later
// What plays, with buttons for it. A click opens its panel.

import QtQuick
import Quickshell.Services.Mpris
import qs.common
import qs.config
import qs.services

MouseArea {
    id: root

    readonly property MprisPlayer player: Media.player
    readonly property bool filled: Config.quick.style === "tiles"
    readonly property int edge: filled ? Config.px(9) : 0
    signal opened()

    implicitHeight: picture.height + 2 * edge
    hoverEnabled: true
    onClicked: opened()

    Rectangle {
        visible: root.filled
        anchors.fill: parent
        radius: Config.px(18)
        color: Qt.alpha(Config.theme.text, root.containsMouse ? 0.13 : 0.1)
        Behavior on color { ColorAnimation { duration: 150 } }
    }
    MediaPicture {
        id: picture
        x: root.edge
        y: root.edge
        size: Config.px(46)
        radius: Config.px(12)
        source: root.player?.trackArtUrl ?? ""
    }
    Column {
        anchors {
            left: picture.right
            leftMargin: Config.px(11)
            right: buttons.left
            rightMargin: Config.px(6)
            verticalCenter: parent.verticalCenter
        }
        Label {
            width: parent.width
            text: root.player?.trackTitle ?? ""
            elide: Text.ElideRight
            font.pixelSize: Config.px(14)
        }
        PanelHeading {
            width: parent.width
            text: root.player?.trackArtist || (root.player?.identity ?? "")
            elide: Text.ElideRight
            font.pixelSize: Config.px(12)
        }
    }
    Row {
        id: buttons
        readonly property bool all: root.width > Config.px(240)
        anchors {
            right: parent.right
            rightMargin: root.edge
            verticalCenter: parent.verticalCenter
        }
        component Button: PanelButton {
            implicitHeight: Config.px(36)
            opacity: enabled ? 1 : 0.4
        }
        Button {
            visible: buttons.all
            icon: "skip_previous"
            enabled: root.player?.canGoPrevious ?? false
            onClicked: root.player.previous()
        }
        Button {
            icon: root.player?.isPlaying ? "pause" : "play_arrow"
            enabled: root.player?.canTogglePlaying ?? false
            onClicked: root.player.togglePlaying()
        }
        Button {
            visible: buttons.all
            icon: "skip_next"
            enabled: root.player?.canGoNext ?? false
            onClicked: root.player.next()
        }
    }
}

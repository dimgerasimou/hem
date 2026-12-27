// SPDX-License-Identifier: GPL-3.0-or-later
// A list that opens in the place of a panel, with a way back. It scrolls when it
// gets long.

import QtQuick
import qs.common
import qs.config

Column {
    id: list

    required property int across
    property string title
    property string empty               // what it says when there is nothing
    property int count
    default property alias entries: inside.data
    signal back()

    spacing: Config.px(6)

    PanelButton {
        icon: "chevron_left"
        text: list.title
        onClicked: list.back()
    }
    PanelHeading {
        visible: list.count === 0
        x: Config.px(12)
        text: list.empty
    }
    Flickable {
        width: list.across
        height: Math.min(contentHeight, Config.px(38 * 9))
        contentHeight: inside.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Column {
            id: inside
            width: parent.width
            spacing: Config.px(2)
        }
    }

    component Entry: MouseArea {
        id: entry
        property string icon
        property string title
        property string note
        property bool chosen: false

        width: parent?.width ?? 0
        implicitHeight: Config.px(38)
        hoverEnabled: true

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: entry.chosen ? Config.theme.accent : Qt.alpha(Config.theme.text, entry.containsMouse ? 0.13 : 0)
            Behavior on color { ColorAnimation { duration: 150 } }
        }
        Icon {
            id: picture
            x: Config.px(12)
            anchors.verticalCenter: parent.verticalCenter
            name: entry.icon
            color: note.color
            font.pixelSize: Config.px(20)
        }
        Label {
            anchors {
                left: picture.right
                leftMargin: Config.px(10)
                right: note.left
                rightMargin: Config.px(10)
                verticalCenter: parent.verticalCenter
            }
            text: entry.title
            color: note.color
            elide: Text.ElideRight
            font.pixelSize: Config.px(14)
        }
        Label {
            id: note
            anchors {
                right: parent.right
                rightMargin: Config.px(14)
                verticalCenter: parent.verticalCenter
            }
            text: entry.note
            color: entry.chosen ? Config.theme.background : Config.theme.text
            opacity: 0.75
            font.pixelSize: Config.px(12)
        }
    }
}

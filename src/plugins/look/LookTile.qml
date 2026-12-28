// SPDX-License-Identifier: GPL-3.0-or-later
// What the wallpapers and the themes have in common.

import QtQuick
import qs.common
import qs.config

MouseArea {
    id: tile

    required property int index
    required property var grid
    readonly property var entry: grid.entries[index] ?? null
    readonly property bool used: grid.used === index
    readonly property bool focused: grid.focused === index
    readonly property bool pointed: containsMouse && !grid.keys || focused

    width: grid.tileWidth
    height: grid.tileHeight
    z: focused ? 3 : 0          // over the ring of the one in use
    hoverEnabled: true
    onClicked: grid.pick(index)

    Rectangle {
        z: 1
        anchors.fill: parent
        visible: tile.pointed && !tile.used || tile.focused
        radius: tile.grid.corner
        color: "transparent"
        border.color: Qt.alpha(Config.theme.text, tile.focused ? 1 : 0.5)
        border.width: tile.grid.line
        Rectangle {
            anchors.fill: parent
            anchors.margins: tile.grid.line
            visible: tile.focused
            radius: parent.radius - tile.grid.line
            color: "transparent"
            border.color: Config.theme.background
            border.width: 2
        }
    }
    // on a wallpaper, the ring alone can be hard to see
    Rectangle {
        z: 1
        x: parent.width - width - Config.px(8)
        y: Config.px(8)
        width: Config.px(20)
        height: width
        radius: width / 2
        color: Config.theme.accent
        scale: tile.used ? 1 : 0
        visible: scale > 0
        Behavior on scale {
            enabled: Config.bar.animation !== "none"
            NumberAnimation { duration: 200; easing.type: Easing.OutBack }
        }
        Icon {
            anchors.fill: parent
            name: "done"
            color: Config.theme.background
            font.pixelSize: Config.px(15)
        }
    }
}

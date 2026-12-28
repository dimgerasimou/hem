// SPDX-License-Identifier: GPL-3.0-or-later
// The entries next to each other: programs with their names, or symbols.

import QtQuick
import qs.common
import qs.config
import qs.plugins

GridView {
    id: grid

    required property var launcher
    readonly property bool symbols: launcher.source.layout === "symbols"
    readonly property int columns: symbols ? Math.floor(width / Config.px(52)) : Plugins.options.launcher.columns

    model: visible ? launcher.entries.length : 0
    cellWidth: Math.floor(width / columns)
    cellHeight: symbols ? cellWidth : Config.px(116)
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    onMovementStarted: scroll.settle()

    function show(index) {
        const top = Math.floor(index / columns) * cellHeight;
        const wanted = Math.max(top + cellHeight - height, Math.min(top, scroll.running ? scroll.target : contentY));
        if (!scroll.running)
            scroll.value = contentY;
        scroll.target = wanted;
    }

    component Follow: Spring {
        still: grid.launcher.still || grid.launcher.fades
        stiffness: grid.launcher.fluid ? 380 : 700
        damping: grid.launcher.fluid ? 0.75 : 1
    }
    Spring {
        id: scroll
        still: grid.launcher.still
        stiffness: 500
        onValueChanged: if (running || still) grid.contentY = value
    }
    Follow {
        id: along
        target: grid.launcher.at % grid.columns * grid.cellWidth
    }
    Follow {
        id: down
        target: Math.floor(grid.launcher.at / grid.columns) * grid.cellHeight
    }
    Rectangle {
        parent: grid.contentItem
        visible: grid.count > 0
        x: along.value
        y: down.value
        width: grid.cellWidth
        height: grid.cellHeight
        radius: Config.px(16)
        color: Qt.alpha(Config.theme.accent, 0.3)
    }

    delegate: MouseArea {
        id: tile

        required property int index
        readonly property var entry: grid.launcher.entries[index] ?? ({ title: "" })
        readonly property bool asking: grid.launcher.asking !== null && grid.launcher.asking.key === entry.key

        width: grid.cellWidth
        height: grid.cellHeight
        hoverEnabled: true
        onPositionChanged: grid.launcher.select(index)
        onClicked: grid.launcher.choose(entry)

        Text {
            visible: grid.symbols
            anchors.fill: parent
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: tile.entry.glyph ?? ""
            color: Config.theme.text
            font.family: tile.entry.font ?? Config.hem.font
            font.pixelSize: Config.px(26)
        }
        Icon {
            visible: !grid.symbols && picture.status !== Image.Ready
            anchors.fill: picture
            name: tile.entry.icon ?? ""
            font.pixelSize: Config.px(38)
        }
        Image {
            id: picture
            x: (parent.width - width) / 2
            y: Config.px(12)
            width: Config.px(48)
            height: width
            sourceSize: Qt.size(2 * width, 2 * height)
            asynchronous: true
            source: Launch.picture(tile.entry.app)
        }
        Label {
            visible: !grid.symbols
            x: Config.px(8)
            y: Config.px(68)
            width: parent.width - 2 * x
            horizontalAlignment: Text.AlignHCenter
            text: tile.asking ? tile.entry.question : tile.entry.title
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            font.pixelSize: Config.px(13)
        }
    }
}

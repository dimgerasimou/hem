// SPDX-License-Identifier: GPL-3.0-or-later
// The buttons under the area: what to draw, in which color, and what to do with it.

import QtQuick
import qs.common
import qs.config
import qs.panels

Rectangle {
    id: root

    required property var board
    readonly property var all: [
        { name: "arrow", icon: "north_east", key: "a" },
        { name: "box", icon: "check_box_outline_blank", key: "b" },
        { name: "pen", icon: "edit", key: "p" },
        { name: "marker", icon: "ink_highlighter", key: "m" },
        { name: "text", icon: "title", key: "t" },
        { name: "hide", icon: "blur_on", key: "h" }
    ]
    readonly property var colors: [Config.theme.error, Config.theme.warning, Config.theme.good, Config.theme.accent, "#ffffff", "#000000"]

    readonly property var part: board.shown
    readonly property int gap: Config.px(14)
    x: Math.max(gap, Math.min(board.width - width - gap, part.x + (part.width - width) / 2))
    y: part.y + part.height + height + 2 * gap < board.height ? part.y + part.height + gap
        : part.y > height + 2 * gap ? part.y - height - gap
        : part.y + part.height - height - gap

    width: row.width + 2 * Config.px(8)
    height: Config.px(54)
    radius: height / 2
    color: Qt.alpha(Config.theme.background, Math.max(0.9, Config.theme.opacity))
    border.color: Config.theme.border
    border.width: Config.theme.border_width

    // nothing below it gets the mouse
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.AllButtons
        onWheel: event => event.accepted = true
    }

    component Line: Item {
        width: Config.px(13)
        height: Config.px(38)
        Rectangle {
            anchors.centerIn: parent
            width: Config.px(1)
            height: Config.px(22)
            color: Qt.alpha(Config.theme.text, 0.2)
        }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Config.px(2)

        Repeater {
            model: root.all
            PanelButton {
                required property var modelData
                icon: modelData.icon
                chosen: root.board.tool === modelData.name
                onClicked: root.board.tool = chosen ? "" : modelData.name
            }
        }
        Line {}
        Repeater {
            model: root.colors
            MouseArea {
                id: dot
                required property var modelData
                readonly property bool chosen: Qt.colorEqual(root.board.ink, modelData)
                width: Config.px(28)
                height: Config.px(38)
                hoverEnabled: true
                onClicked: root.board.ink = modelData
                Rectangle {
                    anchors.centerIn: parent
                    width: Config.px(dot.chosen ? 24 : 18)
                    height: width
                    radius: width / 2
                    color: "transparent"
                    border.color: dot.chosen ? Config.theme.text : "transparent"
                    border.width: Config.px(2)
                    Rectangle {
                        anchors.centerIn: parent
                        width: Config.px(dot.containsMouse && !dot.chosen ? 18 : 16)
                        height: width
                        radius: width / 2
                        color: dot.modelData
                        border.color: Qt.alpha(Config.theme.text, 0.3)
                        border.width: Config.px(1)
                    }
                }
            }
        }
        Line {}
        PanelButton {
            icon: "undo"
            enabled: root.board.marks.length > 0
            opacity: enabled ? 1 : 0.4
            onClicked: root.board.undo()
        }
        Line {}
        PanelButton {
            icon: "close"
            onClicked: root.board.shot.close()
        }
        PanelButton {
            visible: root.board.shot.readsText
            icon: "match_case"
            onClicked: root.board.takeText()
        }
        PanelButton {
            icon: "content_copy"
            onClicked: root.board.take(true, false)
        }
        PanelButton {
            icon: "save"
            onClicked: root.board.take(false, true)
        }
        PanelButton {
            readonly property var options: root.board.shot.options
            icon: "done"
            chosen: true
            onClicked: root.board.take(options.copy, options.save || !options.copy)
        }
    }
}

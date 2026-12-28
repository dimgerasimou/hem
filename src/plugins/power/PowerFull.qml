// SPDX-License-Identifier: GPL-3.0-or-later
// The buttons in the middle of the screen, as cards, circles or only icons,
// under a greeting.

import QtQuick
import qs.common
import qs.config
import qs.plugins

Item {
    id: full

    required property var menu
    required property var screen
    readonly property var buttons: menu.buttons
    readonly property string style: Plugins.options.power.style
    readonly property bool cards: style === "cards"
    readonly property int gap: Config.px(cards ? 24 : 56)
    readonly property int size: Math.min(screen.height * (Plugins.options.power.size || (cards ? 20 : 11)) / 100,
        (screen.width * 0.9 - (buttons.length - 1) * gap) / buttons.length)

    // room for a highlight that swings past the first or the last
    implicitWidth: content.width + Config.px(80)
    implicitHeight: content.height + Config.px(80)

    Column {
        id: content
        anchors.centerIn: parent
        spacing: Config.px(56)

        ParallelAnimation {
            running: Plugins.options.power.animation !== "none"
            NumberAnimation { target: content; property: "opacity"; from: 0; to: 1; duration: 220; easing.type: Easing.OutCubic }
            NumberAnimation { target: content; property: "scale"; from: 0.94; to: 1; duration: 320; easing.type: Easing.OutCubic }
        }

        Column {
            visible: greeting.text !== ""
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Config.px(8)

            Label {
                id: greeting
                anchors.horizontalCenter: parent.horizontalCenter
                text: Plugins.options.power.greeting.replace("{name}", Person.name)
                font.pixelSize: Config.px(34)
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: full.menu.uptime
                color: Qt.alpha(Config.theme.text, 0.85)
                font.pixelSize: Config.px(17)
                font.weight: Font.Medium
            }
        }

        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: full.buttons.length * (full.size + full.gap) - full.gap
            height: full.size + (full.cards ? 0 : Config.px(44))

            Repeater {
                model: full.style === "plain" ? 0 : full.buttons.length
                Rectangle {
                    required property int index
                    x: index * (full.size + full.gap)
                    width: full.size
                    height: full.size
                    radius: full.cards ? Config.px(24) : full.size / 2
                    color: Qt.alpha(Qt.tint(Config.theme.background, Qt.alpha(Config.theme.surface, 0.45)), 0.85)
                }
            }

            Highlight {
                id: highlight
                visible: full.style !== "plain" && full.menu.at >= 0
                motion: full.menu
                from: full.menu.at * (full.size + full.gap)
                length: full.size
                thickness: full.size
                corner: full.cards ? Config.px(24) : full.size / 2
            }

            Repeater {
                model: full.buttons
                Item {
                    id: button
                    required property string modelData
                    required property int index
                    readonly property bool selected: full.menu.selected === modelData
                    readonly property color onIt: highlight.tint(x + width / 2, icon.width / 2,
                        full.style === "plain" ? Qt.alpha(Config.theme.text, 0.85) : Config.theme.text,
                        full.style === "plain" ? Config.theme.accent : Config.theme.background)

                    x: index * (full.size + full.gap)
                    width: full.size
                    height: parent.height

                    PowerSpring {
                        id: size
                        menu: full.menu
                        target: button.selected && !full.cards ? 1.15 : 1
                        value: 1
                    }
                    Icon {
                        id: icon
                        x: (parent.width - width) / 2
                        y: (full.size - height) / 2 - (full.cards ? full.size * 0.08 : 0)
                        name: button.modelData
                        color: button.onIt
                        scale: size.value
                        font.pixelSize: full.size * (full.cards ? 0.32 : full.style === "plain" ? 0.62 : 0.4)
                    }
                    Label {
                        anchors {
                            horizontalCenter: parent.horizontalCenter
                            bottom: parent.bottom
                            bottomMargin: full.cards ? full.size * 0.13 : 0
                        }
                        text: full.menu.label(button.modelData)
                        color: full.cards || full.style === "plain" ? button.onIt : Config.theme.text
                        font.pixelSize: Config.px(16)
                    }
                    Label {
                        visible: full.cards
                        anchors {
                            top: parent.top
                            right: parent.right
                            topMargin: Config.px(12)
                            rightMargin: Config.px(16)
                        }
                        text: Plugins.options.power.keys[button.modelData].toUpperCase()
                        color: Qt.alpha(button.onIt, 0.6)
                        font.pixelSize: Config.px(13)
                    }

                    PowerMouse {
                        menu: full.menu
                        name: button.modelData
                    }
                }
            }
        }
    }
}

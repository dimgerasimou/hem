// SPDX-License-Identifier: GPL-3.0-or-later
// The buttons in a small bar anywhere on the screen. Lying, the chosen button
// opens up to show its name; standing, the name is beside the bar.

import QtQuick
import qs.common
import qs.config
import qs.plugins

Item {
    id: dock

    required property var menu
    required property var screen
    readonly property var buttons: menu.buttons
    readonly property bool vertical: Placement.isVertical(Plugins.options.power)
    readonly property int gap: Config.px(8)
    readonly property int padding: Config.px(12)
    readonly property int count: buttons.length
    readonly property int size: Math.min(screen.height * (Plugins.options.power.size || 8) / 100,
        ((vertical ? screen.height : screen.width) * 0.9 - count * gap - 2 * padding) / (count + (vertical ? 0 : 1.5)))

    // room for the longest name, so the bar keeps its width
    readonly property int longest: widest(metrics.font)
    readonly property int nameWidth: longest + size * 0.3
    readonly property int length: count * (size + gap) - gap + (vertical || count === 0 ? 0 : nameWidth)

    // room beside a standing bar, on both sides unless it is at one
    readonly property int room: vertical ? longest + Config.px(56) : 0
    readonly property bool atSide: Placement.at(Plugins.options.power, "left") || Placement.at(Plugins.options.power, "right")
    implicitWidth: bar.width + room * (atSide ? 1 : 2)
    implicitHeight: bar.height

    // what is blurred
    readonly property Item panel: bar
    readonly property Item label: beside.visible ? beside : null

    // takes the font, so it is measured again when that changes
    function widest(font) {
        return Math.max(0, ...buttons.map(b => metrics.advanceWidth(menu.names[b])));
    }

    function along(index) {
        return index * (size + gap) + (!vertical && menu.at >= 0 && index > menu.at ? nameWidth : 0);
    }

    FontMetrics {
        id: metrics
        font: besideName.font
    }

    Glass {
        id: bar
        visible: dock.count > 0
        x: Placement.at(Plugins.options.power, "left") ? 0 : dock.room
        width: (dock.vertical ? dock.size : dock.length) + 2 * dock.padding
        height: (dock.vertical ? dock.length : dock.size) + 2 * dock.padding

        // a click between the buttons doesn't close the menu
        MouseArea { anchors.fill: parent }

        Item {
            anchors.fill: parent
            anchors.margins: dock.padding

            Highlight {
                id: highlight
                visible: dock.menu.at >= 0
                motion: dock.menu
                vertical: dock.vertical
                from: dock.along(dock.menu.at)
                length: dock.size + (dock.vertical ? 0 : dock.nameWidth)
                thickness: dock.size
            }

            Repeater {
                model: dock.buttons
                Item {
                    id: button
                    required property string modelData
                    required property int index
                    readonly property bool selected: dock.menu.selected === modelData
                    readonly property bool opened: selected && !dock.vertical
                    // keeps the icon and the name in the middle
                    readonly property real slack: opened ? (dock.nameWidth - dock.size * 0.3 - name.implicitWidth) / 2 : 0

                    x: dock.vertical ? 0 : dock.along(index)
                    y: dock.vertical ? dock.along(index) : 0
                    width: dock.size + (opened ? dock.nameWidth : 0)
                    height: dock.size

                    // the button is there at once, what it shows moves
                    PowerSpring {
                        id: place
                        menu: dock.menu
                        target: button.x + button.slack
                    }

                    Icon {
                        id: icon
                        x: dock.vertical ? 0 : place.value - button.x
                        width: dock.size
                        height: dock.size
                        name: button.modelData
                        color: highlight.tint((dock.vertical ? button.y : place.value) + dock.size / 2, dock.size * 0.2,
                            Config.theme.text, Config.theme.background)
                        font.pixelSize: dock.size * 0.42
                    }
                    Label {
                        id: name
                        x: icon.x + dock.size * 0.92
                        height: dock.size
                        verticalAlignment: Text.AlignVCenter
                        text: dock.menu.label(button.modelData)
                        color: Config.theme.background
                        opacity: button.opened ? 1 : 0
                        font: metrics.font
                        Behavior on opacity {
                            enabled: !dock.menu.still
                            NumberAnimation { duration: button.opened ? 180 : 60 }
                        }
                    }

                    PowerMouse {
                        menu: dock.menu
                        name: button.modelData
                    }
                }
            }
        }
    }

    Glass {
        id: beside
        visible: dock.vertical && dock.menu.at >= 0
        x: Placement.at(Plugins.options.power, "right") ? bar.x - width - Config.px(12) : bar.x + bar.width + Config.px(12)
        y: bar.y + dock.padding + besidePlace.value + Math.round((dock.size - height) / 2)
        width: besideWidth.value
        height: Config.px(48)
        clip: true

        PowerSpring {
            id: besidePlace
            menu: dock.menu
            target: dock.along(dock.menu.at)
        }
        PowerSpring {
            id: besideWidth
            menu: dock.menu
            target: besideName.implicitWidth + Config.px(40)
        }

        Label {
            id: besideName
            anchors.centerIn: parent
            text: dock.menu.label(dock.menu.selected)
            font.pixelSize: Config.px(18)
        }
    }
}

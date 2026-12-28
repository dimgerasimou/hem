// SPDX-License-Identifier: GPL-3.0-or-later
// The tags, with the one that shows marked by something that moves from one to
// the other.

import QtQuick
import qs.common
import qs.config
import qs.services

BarItem {
    id: item

    readonly property bool dots: options.look === "dots"
    readonly property var tags: Compositor.desks[bar.screen.name]?.tags ?? []
    readonly property int size: bar.unit(dots ? 8 : 30)
    readonly property int chosenSize: size + 2 * bar.unit(dots ? 9 : 14)
    readonly property int gap: bar.unit(dots ? 7 : 3)
    ends: bar.unit(3)
    shown: tags.length > 0

    // the first one, if several show; the rest are marked without moving
    readonly property int first: tags.find(t => t.selected)?.number ?? 0
    property int chosen: 0
    onFirstChanged: {
        movement.forward = first > chosen;
        chosen = first;
    }

    QtObject {
        id: movement
        readonly property bool still: item.bar.still
        readonly property bool fluid: item.bar.fluid
        readonly property bool fades: item.bar.fades
        property bool forward
    }

    function sizeOf(tag) {
        return tag.selected ? chosenSize + gap
            : options.show_empty || tag.occupied || tag.urgent || tag.elsewhere ? size + gap : 0;
    }

    Item {
        implicitWidth: item.bar.vertical ? item.bar.itemSize : item.gap + total
        implicitHeight: item.bar.vertical ? item.gap + total : item.bar.itemSize
        width: implicitWidth
        height: implicitHeight
        readonly property real total: item.tags.reduce((sum, t) => sum + item.sizeOf(t), 0)

        Highlight {
            id: highlight
            motion: movement
            visible: item.chosen > 0
            vertical: item.bar.vertical
            x: vertical ? (parent.width - thickness) / 2 : item.gap
            y: vertical ? item.gap : (parent.height - thickness) / 2
            from: item.tags.reduce((sum, t) => t.number < item.chosen ? sum + item.sizeOf(t) : sum, 0)
            length: item.chosenSize
            thickness: item.size
        }

        Flow {
            flow: item.bar.vertical ? Flow.TopToBottom : Flow.LeftToRight

            Repeater {
                model: item.tags.length
                Item {
                    id: tag
                    required property int index
                    readonly property var now: item.tags[index] ?? ({ number: 0 })
                    readonly property bool more: now.selected && now.number !== item.chosen
                    readonly property color plain: now.urgent ? Config.theme.error
                        : Qt.alpha(Config.theme.text, now.occupied || now.selected ? 1 : 0.4)
                    readonly property real centre: (item.bar.vertical ? y : x) + (extent.value - item.gap) / 2

                    visible: extent.value > 0.5
                    width: item.bar.vertical ? item.bar.itemSize : extent.value
                    height: item.bar.vertical ? extent.value : item.bar.itemSize

                    BarSpring {
                        id: extent
                        bar: item.bar
                        target: item.sizeOf(tag.now)
                        Component.onCompleted: settle()
                    }

                    // A dot keeps its size and goes away under the moving one, unless
                    // it is another that is chosen too.
                    BarSpring {
                        id: dot
                        bar: item.bar
                        target: tag.more ? item.chosenSize : item.size
                        Component.onCompleted: settle()
                    }

                    Rectangle {
                        readonly property real length: Math.max(0, Math.min(extent.value - item.gap, item.dots ? dot.value : Infinity))
                        readonly property real begin: tag.centre - (item.bar.vertical ? tag.y : tag.x) + item.gap - length / 2
                        x: item.bar.vertical ? (tag.width - width) / 2 : begin
                        y: item.bar.vertical ? begin : (tag.height - height) / 2
                        width: item.bar.vertical ? item.size : length
                        height: item.bar.vertical ? length : item.size
                        radius: Math.min(width, height) / 2
                        opacity: item.dots ? 1 - highlight.covers(tag.centre, length / 2) : 1
                        color: tag.more ? Config.theme.accent
                            : item.dots ? tag.plain
                            : tag.now.urgent ? Qt.alpha(Config.theme.error, 0.2)
                            : Qt.alpha(Config.theme.text, mouse.containsMouse && !tag.now.selected ? 0.13 : 0)
                        // it shows on another monitor
                        border.width: tag.now.elsewhere ? item.bar.unit(1.5) : 0
                        border.color: Qt.alpha(Config.theme.accent, 0.7)
                        Behavior on color { ColorAnimation { duration: 200 } }
                    }
                    BarText {
                        bar: item.bar
                        visible: !item.dots
                        // it comes and goes with the room it has
                        readonly property real room: Math.max(0, Math.min(1, (extent.value - item.gap) / item.size))
                        scale: room
                        opacity: room
                        // on whole pixels at rest, and between them on the way
                        readonly property real grown: (extent.value - item.gap - item.size) / 2
                        x: item.bar.vertical ? Math.round((tag.width - width) / 2)
                            : item.gap + Math.round((item.size - width) / 2) + grown
                        y: item.bar.vertical ? item.gap + Math.round((item.size - height) / 2) + grown
                            : Math.round((tag.height - height) / 2)
                        text: item.options.labels[tag.now.number - 1] ?? tag.now.number
                        color: tag.more ? Config.theme.background
                            : highlight.tint(tag.centre, implicitWidth / 2, tag.plain, Config.theme.background)
                        font.pixelSize: item.bar.unit(14)
                    }
                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: event => {
                            if (event.button === Qt.LeftButton)
                                Compositor.showTag(item.bar.screen.name, tag.now.number);
                            else
                                Compositor.toggleTag(item.bar.screen.name, tag.now.number);
                        }
                    }
                }
            }
        }
    }
}

// SPDX-License-Identifier: GPL-3.0-or-later
// Items without a gap between them.

import QtQuick
import qs.config
import qs.plugins

Item {
    id: group

    required property var modelData     // a name or a list of names
    required property int index
    required property var side
    property real offsetX
    property real offsetY

    readonly property var bar: side.bar
    readonly property var names: typeof modelData === "string" ? [modelData] : Array.from(modelData)
    readonly property bool inPill: side.pills

    // It comes and goes with its items: 0 is gone, 1 is there.
    readonly property real presence: Math.min(1, inner / bar.itemSize)
    readonly property real inner: bar.vertical ? row.height : row.width
    readonly property real length: inner + (inPill ? 2 * bar.padding * presence : 0)
    readonly property alias region: pill.region

    width: bar.vertical ? bar.thickness : length + side.gap * presence
    height: bar.vertical ? length + side.gap * presence : bar.thickness

    BarPill {
        id: pill
        bar: group.bar
        visible: group.inPill && group.presence > 0
        x: group.bar.vertical ? 0 : (group.width - width) / 2
        y: group.bar.vertical ? (group.height - height) / 2 : 0
        width: group.bar.vertical ? group.bar.thickness : group.length
        height: group.bar.vertical ? group.length : group.bar.thickness
        offsetX: group.offsetX + group.x
        offsetY: group.offsetY + group.y
        opacity: group.presence
    }

    // the line before it
    Rectangle {
        readonly property int size: group.bar.unit(18)
        visible: group.side.joined && group.index > group.side.first
        opacity: 0.25 * group.presence
        color: Config.theme.text
        x: group.bar.vertical ? (group.width - width) / 2 : 0
        y: group.bar.vertical ? 0 : (group.height - height) / 2
        width: group.bar.vertical ? size : 1
        height: group.bar.vertical ? 1 : size
    }

    Flow {
        id: row
        // not by anchors: they keep to whole pixels, which makes it stutter
        x: (parent.width - width) / 2
        y: (parent.height - height) / 2
        flow: group.bar.vertical ? Flow.TopToBottom : Flow.LeftToRight
        spacing: group.bar.unit(2)

        Repeater {
            model: group.names
            Loader {
                required property string modelData
                visible: item?.present ?? false
                // "clock" is ClockItem.qml, "custom.vpn" is CustomItem.qml
                readonly property string kind: modelData.split(".")[0]
                readonly property string file: Plugins.itemFile(modelData)
                    || (kind === "custom" || Config.hemItems.includes(kind) ? kind[0].toUpperCase() + kind.slice(1) + "Item.qml" : "")
                onFileChanged: setSource(file, { bar: group.bar, name: modelData })
            }
        }
    }
}

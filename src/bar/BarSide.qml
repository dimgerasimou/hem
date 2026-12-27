// SPDX-License-Identifier: GPL-3.0-or-later
// The groups of items at one end of the bar or in its middle.

import QtQuick

Item {
    id: root

    required property var bar
    required property var entries       // of the settings: names, or lists of names
    required property real along        // where it begins
    property bool joined: false         // all in one piece, with lines in between
    property bool pills: bar.style === "pills"      // a pill for every group
    property bool background: joined

    readonly property real length: row.length + (joined ? Math.min(row.length, 2 * bar.padding) : 0)
    readonly property real gap: joined ? bar.unit(11) : bar.look.gap ?? 0
    readonly property var regions: background ? [pill.region] : pills ? groups.map(g => g.region) : []

    property var groups: []
    readonly property int first: groups.findIndex(g => g.presence > 0)

    x: bar.vertical ? bar.across : along
    y: bar.vertical ? along : bar.across
    width: bar.vertical ? bar.thickness : length
    height: bar.vertical ? length : bar.thickness

    BarPill {
        id: pill
        bar: root.bar
        visible: root.background && row.length > 0
        anchors.fill: parent
        offsetX: root.x
        offsetY: root.y
    }

    Flow {
        id: row
        // every group has half a gap on both sides
        readonly property real length: Math.max(0, (root.bar.vertical ? height : width) - root.gap)
        readonly property real begin: (root.joined ? root.bar.padding : 0) - root.gap / 2
        x: root.bar.vertical ? 0 : begin
        y: root.bar.vertical ? begin : 0
        flow: root.bar.vertical ? Flow.TopToBottom : Flow.LeftToRight

        Repeater {
            id: repeater
            model: root.entries
            BarGroup {
                side: root
                offsetX: root.x + row.x
                offsetY: root.y + row.y
            }
            onItemAdded: root.collect()
            onItemRemoved: root.collect()
        }
    }

    function collect() {
        groups = Array.from({ length: repeater.count }, (_, i) => repeater.itemAt(i)).filter(g => g);
    }
}

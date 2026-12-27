// SPDX-License-Identifier: GPL-3.0-or-later
// The background of the bar that goes from end to end, with corners that round
// off the screen below it. It is drawn as if at the top and then turned.

import QtQuick
import QtQuick.Shapes
import Quickshell
import qs.config

Item {
    id: strip

    required property var bar
    readonly property real shift: bar.edgeFirst ? -bar.away.value : bar.away.value
    x: bar.vertical ? shift : 0
    y: bar.vertical ? 0 : shift
    width: parent.width
    height: parent.height
    readonly property int corners: bar.corners
    readonly property int thickness: bar.thickness
    readonly property int length: bar.length

    readonly property Region region: Region {
        item: strip.edge
        regions: [firstCorner, lastCorner]
    }
    readonly property Item edge: Item {
        parent: strip.bar.contentItem
        x: strip.x + (strip.bar.position === "right" ? strip.corners : 0)
        y: strip.y + (strip.bar.position === "bottom" ? strip.corners : 0)
        width: strip.bar.vertical ? strip.thickness : strip.length
        height: strip.bar.vertical ? strip.length : strip.thickness
    }

    component Corner: BarCorner {
        bar: strip.bar
        size: strip.corners
        across: strip.shift + (strip.bar.edgeFirst ? strip.thickness : 0)
    }
    Corner {
        id: firstCorner
        along: 0
        after: true
    }
    Corner {
        id: lastCorner
        along: strip.length - strip.corners
        after: false
    }

    Shape {
        anchors.centerIn: parent
        width: strip.length
        height: strip.thickness + strip.corners
        rotation: ({ top: 0, bottom: 180, left: -90, right: 90 })[strip.bar.position]
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            id: outline
            // the other sides of the line are off the screen
            readonly property real out: 20
            fillColor: strip.bar.background
            strokeColor: strip.bar.look.border ? Config.theme.border : "transparent"
            strokeWidth: strip.bar.look.border ? Config.theme.border_width : -1
            startX: -out
            startY: -out
            PathLine { x: strip.length + outline.out; y: -outline.out }
            PathLine { x: strip.length + outline.out; y: strip.thickness + strip.corners }
            PathLine { x: strip.length; y: strip.thickness + strip.corners }
            PathArc {
                x: strip.length - strip.corners
                y: strip.thickness
                radiusX: strip.corners
                radiusY: strip.corners
                direction: PathArc.Counterclockwise
            }
            PathLine { x: strip.corners; y: strip.thickness }
            PathArc {
                x: 0
                y: strip.thickness + strip.corners
                radiusX: strip.corners
                radiusY: strip.corners
                direction: PathArc.Counterclockwise
            }
            PathLine { x: -outline.out; y: strip.thickness + strip.corners }
            PathLine { x: -outline.out; y: -outline.out }
        }
    }
}

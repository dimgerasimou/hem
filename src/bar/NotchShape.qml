// SPDX-License-Identifier: GPL-3.0-or-later
// The background of the notch: flat at the edge of the screen, which it meets
// in round corners. It is drawn as if at the top and then turned.

import QtQuick
import QtQuick.Shapes
import qs.config

Shape {
    id: notch

    required property var bar
    required property real length
    required property real depth
    required property real round
    required property real corners

    width: length + 2 * corners
    height: depth
    rotation: ({ top: 0, bottom: 180, left: -90, right: 90 })[bar.position]
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        fillColor: notch.bar.background
        strokeColor: notch.bar.look.border ? Config.theme.border : "transparent"
        strokeWidth: notch.bar.look.border ? Config.theme.border_width : -1
        startX: 0
        startY: 0
        PathArc {
            relativeX: notch.corners
            relativeY: notch.corners
            radiusX: notch.corners
            radiusY: notch.corners
        }
        PathLine { relativeX: 0; y: notch.depth - notch.round }
        PathArc {
            relativeX: notch.round
            relativeY: notch.round
            radiusX: notch.round
            radiusY: notch.round
            direction: PathArc.Counterclockwise
        }
        PathLine { x: notch.corners + notch.length - notch.round; relativeY: 0 }
        PathArc {
            relativeX: notch.round
            relativeY: -notch.round
            radiusX: notch.round
            radiusY: notch.round
            direction: PathArc.Counterclockwise
        }
        PathLine { relativeX: 0; y: notch.corners }
        PathArc {
            relativeX: notch.corners
            relativeY: -notch.corners
            radiusX: notch.corners
            radiusY: notch.corners
        }
    }
}

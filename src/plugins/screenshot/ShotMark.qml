// SPDX-License-Identifier: GPL-3.0-or-later
// Something drawn on the screenshot: { kind, color, thickness, points, text }. Pen and
// marker go through all points, and the others from the first to the last.

import QtQuick
import QtQuick.Shapes
import qs.config

Loader {
    id: root

    required property var mark
    required property Item picture      // what is below

    readonly property var first: mark?.points[0] ?? Qt.point(0, 0)
    readonly property var last: mark?.points[mark.points.length - 1] ?? first
    readonly property rect box: Qt.rect(Math.min(first.x, last.x), Math.min(first.y, last.y),
        Math.abs(last.x - first.x), Math.abs(last.y - first.y))
    readonly property real line: ShotStyle.line(mark?.thickness ?? 1)

    active: mark !== null
    sourceComponent: ({ arrow: arrow, box: frame, pen: path, marker: path, text: words, hide: blocks })[mark?.kind]

    Component {
        id: arrow
        Shape {
            preferredRendererType: Shape.CurveRenderer
            readonly property real far: Math.max(1, Math.hypot(root.last.x - root.first.x, root.last.y - root.first.y))
            readonly property real head: Math.min(far, 5 * root.line)
            readonly property point way: Qt.point((root.last.x - root.first.x) / far, (root.last.y - root.first.y) / far)
            // where the head begins
            readonly property point neck: Qt.point(root.last.x - way.x * head, root.last.y - way.y * head)
            ShapePath {
                strokeColor: root.mark.color
                strokeWidth: root.line
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                startX: root.first.x
                startY: root.first.y
                PathLine { relativeX: neck.x - root.first.x + way.x; relativeY: neck.y - root.first.y + way.y }
            }
            ShapePath {
                strokeColor: root.mark.color
                strokeWidth: root.line / 2
                fillColor: root.mark.color
                joinStyle: ShapePath.RoundJoin
                startX: root.last.x
                startY: root.last.y
                PathLine { x: neck.x - way.y * head / 2; y: neck.y + way.x * head / 2 }
                PathLine { x: neck.x + way.y * head / 2; y: neck.y - way.x * head / 2 }
                PathLine { x: root.last.x; y: root.last.y }
            }
        }
    }
    Component {
        id: frame
        Item {
            Rectangle {
                x: root.box.x - root.line / 2
                y: root.box.y - root.line / 2
                width: root.box.width + root.line
                height: root.box.height + root.line
                radius: Math.min(Config.px(6), width / 2, height / 2)
                color: "transparent"
                border.color: root.mark.color
                border.width: root.line
            }
        }
    }
    Component {
        id: path
        Shape {
            readonly property bool marker: root.mark.kind === "marker"
            width: root.picture.width
            height: root.picture.height
            preferredRendererType: Shape.CurveRenderer
            // as a whole, so it isn't darker where it crosses itself
            opacity: marker ? 0.4 : 1
            layer.enabled: marker
            ShapePath {
                strokeColor: root.mark.color
                strokeWidth: root.line * (marker ? 4 : 1)
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathPolyline { path: root.mark.points }
            }
        }
    }
    Component {
        id: words
        Item {
            Text {
                x: root.first.x
                y: root.first.y
                text: root.mark.text
                textFormat: Text.PlainText
                color: root.mark.color
                font.family: Config.hem.font
                font.pixelSize: ShotStyle.letters(root.mark.thickness)
                font.weight: Font.Bold
            }
        }
    }
    // Big blocks, so nobody can read what was there.
    Component {
        id: blocks
        Item {
            ShaderEffectSource {
                readonly property real block: Math.max(Config.px(12), Math.min(root.box.width, root.box.height) / 6)
                x: root.box.x
                y: root.box.y
                width: root.box.width
                height: root.box.height
                sourceItem: root.picture
                sourceRect: root.box
                textureSize: Qt.size(Math.max(1, Math.ceil(width / block)), Math.max(1, Math.ceil(height / block)))
                smooth: false
                live: false
            }
        }
    }
}

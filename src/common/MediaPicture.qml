// SPDX-License-Identifier: GPL-3.0-or-later
// A rounded picture, or a symbol while there is none.

import QtQuick
import QtQuick.Shapes
import qs.config

Item {
    id: picture

    required property int size
    required property string source
    property string symbol: "music_note"
    property real radius: 0
    property color color: Qt.alpha(Config.theme.text, 0.13)     // behind it

    implicitWidth: size
    implicitHeight: size

    Rectangle {
        anchors.fill: parent
        radius: picture.radius
        color: picture.color

        Icon {
            anchors.centerIn: parent
            visible: image.status !== Image.Ready
            name: picture.symbol
            font.pixelSize: picture.size * 0.6
        }
    }
    Image {
        id: image
        width: 2 * picture.size         // smoother than its own size
        height: width
        visible: false
        source: picture.source
        sourceSize: Qt.size(width, height)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        layer.enabled: true
        layer.smooth: true
    }
    // Filled with the picture, because what clips it keeps to whole pixels, and
    // then its edge wobbles while it moves.
    Shape {
        anchors.fill: parent
        visible: image.status === Image.Ready
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillItem: image
            fillTransform: PlanarTransform.fromScale(0.5, 0.5)
            PathRectangle {
                width: picture.width
                height: picture.height
                radius: Math.min(picture.radius, picture.width / 2)
            }
        }
    }
}

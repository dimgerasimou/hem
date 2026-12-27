// SPDX-License-Identifier: GPL-3.0-or-later
// A rounded picture, or a symbol while there is none.

import QtQuick
import Quickshell.Widgets
import qs.config

ClippingRectangle {
    id: picture

    required property int size
    required property string source
    property string symbol: "music_note"

    implicitWidth: size
    implicitHeight: size
    color: Qt.alpha(Config.theme.text, 0.13)

    Icon {
        anchors.centerIn: parent
        visible: image.status !== Image.Ready
        name: picture.symbol
        font.pixelSize: picture.size * 0.6
    }
    Image {
        id: image
        anchors.fill: parent
        source: picture.source
        sourceSize: Qt.size(2 * picture.size, 2 * picture.size)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
}

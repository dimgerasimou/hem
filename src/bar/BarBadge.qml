// SPDX-License-Identifier: GPL-3.0-or-later
// A number next to an icon.

import QtQuick
import qs.config

Rectangle {
    id: badge

    required property var bar
    required property int count

    visible: count > 0
    width: Math.max(height, number.implicitWidth + bar.unit(10))
    height: bar.unit(18)
    radius: height / 2
    color: Config.theme.accent

    BarText {
        id: number
        bar: badge.bar
        anchors.centerIn: parent
        text: badge.count
        color: Config.theme.background
        font.pixelSize: badge.bar.unit(12)
        font.weight: Font.ExtraBold
    }
}

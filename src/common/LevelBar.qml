// SPDX-License-Identifier: GPL-3.0-or-later
// A line that is filled as far as something is.

import QtQuick
import qs.config

Rectangle {
    id: bar

    required property real part         // 0 to 1

    implicitHeight: Config.px(6)
    radius: height / 2
    color: Qt.alpha(Config.theme.text, 0.15)

    Rectangle {
        width: Math.max(height, parent.width * Math.min(1, bar.part))
        height: parent.height
        radius: parent.radius
        color: Config.theme.accent
    }
}

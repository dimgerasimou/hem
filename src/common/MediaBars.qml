// SPDX-License-Identifier: GPL-3.0-or-later
// Four bars that stand while something plays. They can move too, which draws the
// bar again each time, so they take fewer steps than the screen could show.

import QtQuick
import qs.config

Row {
    id: bars

    required property int size
    required property bool playing
    required property bool moving

    readonly property bool dancing: playing && moving && visible
    property real beat: 0

    Timer {
        interval: 50
        running: bars.dancing
        repeat: true
        onTriggered: bars.beat += interval / 1000
    }

    spacing: Math.round(size / 6)
    height: size

    Repeater {
        model: [0.5, 1, 0.65, 0.85]
        Rectangle {
            id: bar
            required property real modelData
            required property int index
            property real level: !bars.playing ? 0.2 : !bars.dancing ? modelData
                : 0.62 + 0.38 * Math.sin(bars.beat * 2 * Math.PI / [0.84, 1.13, 0.71, 0.97][index] + 1.7 * index)
            Behavior on level {
                enabled: !bars.dancing
                NumberAnimation { duration: 250; easing.type: Easing.OutCubic }
            }

            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(2, Math.round(bars.size / 6))
            height: Math.max(width, bars.size * level)
            radius: width / 2
            color: Config.theme.accent
        }
    }
}

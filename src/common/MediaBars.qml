// SPDX-License-Identifier: GPL-3.0-or-later
// Four bars that stand while something plays. They can move too, but then the
// screen is drawn again and again.

import QtQuick
import qs.config

Row {
    id: bars

    required property int size
    required property bool playing
    required property bool moving

    spacing: Math.round(size / 6)
    height: size

    Repeater {
        model: [0.5, 1, 0.65, 0.85]
        Rectangle {
            id: bar
            required property real modelData
            required property int index
            property real level: bars.playing ? modelData : 0.2
            Behavior on level {
                enabled: !dance.running
                NumberAnimation { duration: 250; easing.type: Easing.OutCubic }
            }

            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(2, Math.round(bars.size / 6))
            height: Math.max(width, bars.size * level)
            radius: width / 2
            color: Config.theme.accent

            SequentialAnimation {
                id: dance
                running: bars.playing && bars.moving && bars.visible
                loops: Animation.Infinite
                NumberAnimation { target: bar; property: "level"; to: 0.25; duration: 380 + 90 * bar.index; easing.type: Easing.InOutSine }
                NumberAnimation { target: bar; property: "level"; to: 1; duration: 460 - 50 * bar.index; easing.type: Easing.InOutSine }
                onRunningChanged: if (!running) bar.level = Qt.binding(() => bars.playing ? bar.modelData : 0.2)
            }
        }
    }
}

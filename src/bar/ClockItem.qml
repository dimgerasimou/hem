// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Quickshell

BarItem {
    id: item

    // hours above minutes when standing
    readonly property var lines: bar.vertical ? options.time.split(/[^A-Za-z]+/) : [options.time]
    spacing: bar.vertical ? 0 : bar.unit(8)

    SystemClock {
        id: clock
        precision: item.options.time.includes("s") ? SystemClock.Seconds : SystemClock.Minutes
    }
    Repeater {
        model: item.lines
        BarText {
            required property string modelData
            bar: item.bar
            text: Qt.formatDateTime(clock.date, modelData)
        }
    }
    BarText {
        bar: item.bar
        visible: !bar.vertical && text !== ""
        text: item.options.date && Qt.formatDateTime(clock.date, item.options.date)
        opacity: 0.65
        font.weight: Font.Medium
    }
}

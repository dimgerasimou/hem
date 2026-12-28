// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import qs.config
import qs.services

BarItem {
    id: item

    property var timer: null            // stays while it goes away
    readonly property var next: Timers.next
    onNextChanged: if (next) timer = next
    shown: next !== null

    BarIcon {
        bar: item.bar
        name: item.timer?.ringing ? "notifications_active" : item.timer?.paused ? "timer_pause" : "timer"
        color: item.timer?.ringing ? Config.theme.accent : Config.theme.text
    }
    BarText {
        bar: item.bar
        visible: item.shows(item.options.text) && !item.timer?.ringing
        text: Timers.clock(item.timer?.remaining ?? 0)
        opacity: item.timer?.paused ? 0.65 : 1
    }
}

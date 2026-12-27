// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import qs.config
import qs.services

BarItem {
    id: item

    BarIcon {
        bar: item.bar
        name: DoNotDisturb.on ? "bell-sleep" : "bell"
        opacity: DoNotDisturb.on ? 0.5 : 1

        // some are waiting
        Rectangle {
            x: parent.width - width - item.bar.unit(1)
            y: item.bar.unit(2)
            width: item.bar.unit(8)
            height: width
            radius: width / 2
            color: Config.theme.error
            scale: DoNotDisturb.notifications > 0 ? 1 : 0
            Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.OutBack } }
        }
    }
}

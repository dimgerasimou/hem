// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import qs.config
import qs.services

BarItem {
    id: item

    readonly property int count: Updates.packages.length
    shown: count >= options.least || Updates.needsRestart

    BarIcon {
        bar: item.bar
        name: Updates.needsRestart ? "restart_alt" : "deployed_code"
        color: Updates.needsRestart ? Config.theme.warning : Config.theme.text
    }
    BarBadge {
        bar: item.bar
        count: item.options.count ? item.count : 0
    }
}

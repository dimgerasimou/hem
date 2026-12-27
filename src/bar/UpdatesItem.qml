// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import qs.config
import qs.services

BarItem {
    id: item

    readonly property int count: Updates.packages.length
    shown: count > 0 || Updates.needsRestart

    BarIcon {
        bar: item.bar
        name: Updates.needsRestart ? "restart_alt" : "deployed_code"
        color: Updates.needsRestart ? Config.theme.warning : Config.theme.text
    }
    Rectangle {
        visible: item.count > 0
        width: Math.max(height, number.implicitWidth + item.bar.unit(10))
        height: item.bar.unit(18)
        radius: height / 2
        color: Config.theme.accent
        BarText {
            id: number
            bar: item.bar
            anchors.centerIn: parent
            text: item.count
            color: Config.theme.background
            font.pixelSize: item.bar.unit(12)
            font.weight: Font.ExtraBold
        }
    }
}

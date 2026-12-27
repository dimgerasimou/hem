// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import qs.config
import qs.services

BarItem {
    id: item

    readonly property int percent: Power.percent
    readonly property bool low: Power.onBattery && percent <= Math.max(0, ...Config.popup.low_battery)
    readonly property color level: low ? Config.theme.error : Config.theme.good
    shown: Power.hasBattery
    spacing: bar.unit(3)

    BarIcon {
        bar: item.bar
        visible: !Power.onBattery
        name: "charger"
        color: Config.theme.good
        font.pixelSize: item.bar.unit(16)
    }
    Row {
        spacing: item.bar.unit(2)

        Rectangle {
            id: shell
            width: item.bar.unit(item.bar.vertical ? 28 : 33)
            height: item.bar.unit(17)
            radius: item.bar.unit(6)
            color: Qt.alpha(Config.theme.text, 0.2)

            // cut off at the level, so its corners stay those of the battery
            Item {
                width: shell.width * item.percent / 100
                height: shell.height
                clip: true
                Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                Rectangle {
                    width: shell.width
                    height: shell.height
                    radius: shell.radius
                    color: item.level
                }
            }
            BarText {
                bar: item.bar
                anchors.centerIn: parent
                visible: item.options.percent
                text: item.percent
                color: item.percent > 60 ? Config.theme.background : Config.theme.text
                font.pixelSize: item.bar.unit(12)
                font.weight: Font.ExtraBold
            }
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: item.bar.unit(3)
            height: item.bar.unit(6)
            radius: width / 2
            color: Qt.alpha(Config.theme.text, 0.5)
        }
    }
}

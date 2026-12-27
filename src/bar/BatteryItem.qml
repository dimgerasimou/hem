// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import qs.config
import qs.services

BarItem {
    id: item

    readonly property int percent: Power.percent
    readonly property bool low: Power.onBattery && percent <= Math.max(0, ...Config.popup.low_battery)
    readonly property color level: low ? Config.theme.error : Config.theme.good
    readonly property bool plugged: !Power.onBattery
    readonly property bool onlyBolt: plugged && options.charging === "bolt"
    readonly property bool inside: options.icon && options.percent_inside
    shown: Power.hasBattery && !(plugged && options.hide_from > 0 && percent >= options.hide_from)
    spacing: bar.unit(3)

    BarIcon {
        bar: item.bar
        visible: item.plugged && item.options.charging !== "battery"
        name: "charger"
        width: item.bar.unit(item.onlyBolt ? 18 : 12)
        color: Config.theme.good
        font.pixelSize: item.bar.unit(item.onlyBolt ? 20 : 16)
    }
    Rectangle {
        id: shell
        visible: item.options.icon && !item.onlyBolt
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
            visible: item.options.percent && item.inside
            text: item.percent
            color: item.percent > 60 ? Config.theme.background : Config.theme.text
            font.pixelSize: item.bar.unit(12)
            font.weight: Font.ExtraBold
        }

        // its end, which doesn't count for the room it takes
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            x: parent.width + item.bar.unit(2)
            width: item.bar.unit(3)
            height: item.bar.unit(6)
            radius: width / 2
            color: Qt.alpha(Config.theme.text, 0.5)
        }
    }
    BarText {
        bar: item.bar
        visible: !item.inside && !item.onlyBolt && (item.options.percent || !item.options.icon)
        leftPadding: item.bar.unit(item.options.icon && !item.bar.vertical ? 7 : 0)     // the end of the battery
        text: item.percent
        color: item.low ? Config.theme.error : Config.theme.text
    }
    BarText {
        readonly property int minutes: Power.minutesLeft
        bar: item.bar
        visible: minutes > 0 && item.shows(item.options.time)
        leftPadding: item.bar.unit(5)
        text: `${Math.floor(minutes / 60)}:${String(minutes % 60).padStart(2, "0")}`
        opacity: 0.65
    }
}

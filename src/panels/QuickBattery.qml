// SPDX-License-Identifier: GPL-3.0-or-later
// How full the battery is, and for how long.

import QtQuick
import qs.common
import qs.config
import qs.services

Item {
    id: root

    readonly property int minutes: Power.minutesLeft
    readonly property string time: minutes >= 60 ? `${Math.floor(minutes / 60)} h ${minutes % 60} min` : `${minutes} min`
    readonly property bool low: Power.onBattery && Power.percent <= Math.max(0, ...Config.popup.low_battery)

    implicitHeight: Config.px(42)

    Icon {
        id: picture
        x: Config.px(6)
        anchors.verticalCenter: parent.verticalCenter
        name: Icons.battery(Power.percent, !Power.onBattery)
        color: root.low ? Config.theme.error : Config.theme.good
        font.pixelSize: Config.px(24)
    }
    Column {
        anchors {
            left: picture.right
            leftMargin: Config.px(10)
            right: parent.right
            verticalCenter: parent.verticalCenter
        }
        Label {
            width: parent.width
            text: `${Power.percent}%`
            elide: Text.ElideRight
            font.pixelSize: Config.px(14)
        }
        PanelHeading {
            visible: text !== ""
            width: parent.width
            text: root.minutes > 0 ? (Power.onBattery ? `${root.time} left` : `Full in ${root.time}`) : Power.onBattery ? "" : "Plugged in"
            elide: Text.ElideRight
            font.pixelSize: Config.px(12)
        }
    }
}

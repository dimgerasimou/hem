// SPDX-License-Identifier: GPL-3.0-or-later
// A level with an arrow to what else there is about it.

import QtQuick
import qs.config

Item {
    id: root

    property alias icon: slider.icon
    property alias text: slider.text
    property alias value: slider.value
    property alias max: slider.max
    property alias muted: slider.muted
    property alias step: slider.step
    property bool more: true
    property string arrow: "chevron_right"
    property bool turned: false
    signal moved(percent: int)
    signal iconClicked()
    signal opened()

    implicitHeight: Config.px(42)

    PanelSlider {
        id: slider
        width: parent.width - (button.visible ? button.width + Config.px(4) : 0)
        height: parent.height
        onMoved: percent => root.moved(percent)
        onIconClicked: root.iconClicked()
    }
    PanelButton {
        id: button
        visible: root.more
        x: parent.width - width
        y: Math.round((parent.height - height) / 2)
        implicitHeight: Config.px(36)
        icon: root.arrow
        property real turn: root.turned ? 180 : 0
        picture.rotation: turn
        onClicked: root.opened()
        Behavior on turn { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    }
}

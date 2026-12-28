// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import qs.common
import qs.config

OptionControl {
    id: root
    implicitWidth: Config.px(46)
    implicitHeight: Config.px(26)
    activeFocusOnTab: true
    Keys.onSpacePressed: set(!value)
    Keys.onReturnPressed: set(!value)

    Spring {
        id: along
        still: !root.visible || Config.bar.animation === "none"
        damping: 0.8
        target: root.value ? 1 : 0
        Component.onCompleted: settle()
    }
    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.value ? Config.theme.accent : Qt.alpha(Config.theme.text, 0.2)
        border.color: Config.theme.text
        border.width: root.activeFocus ? 2 : 0
        Behavior on color { ColorAnimation { duration: 150 } }
    }
    Rectangle {
        readonly property int gap: Config.px(4)
        x: gap + along.value * (root.width - width - 2 * gap)
        y: gap
        width: root.height - 2 * gap
        height: width
        radius: width / 2
        color: root.value ? Config.theme.background : Config.theme.text
    }
    MouseArea {
        anchors.fill: parent
        onClicked: root.set(!root.value)
    }
}

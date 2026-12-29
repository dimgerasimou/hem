// SPDX-License-Identifier: GPL-3.0-or-later
// A small screen that shows what a style looks like.

import QtQuick
import qs.common
import qs.config

MouseArea {
    id: root

    required property string name
    property bool chosen: false
    default property alias content: screen.data
    readonly property alias screen: screen

    height: Config.px(96)
    hoverEnabled: true
    activeFocusOnTab: true
    Keys.onSpacePressed: clicked(null)
    Keys.onReturnPressed: clicked(null)

    Rectangle {
        anchors.fill: parent
        radius: Config.px(16)
        color: Qt.alpha(Config.theme.text, root.containsMouse ? 0.12 : 0.06)
        border.color: root.activeFocus ? Config.theme.text : Config.theme.accent
        border.width: root.activeFocus || root.chosen ? 2 : 0
    }
    Rectangle {
        id: screen
        x: Config.px(8)
        y: x
        width: parent.width - 2 * x
        height: Config.px(58)
        radius: Config.px(9)
        color: Qt.alpha(Config.theme.text, 0.14)
        clip: true
    }
    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        y: screen.y + screen.height + Config.px(6)
        text: Files.nice(root.name)
        font.pixelSize: Config.px(13)
    }
}

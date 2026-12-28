// SPDX-License-Identifier: GPL-3.0-or-later
// What to look for among the wallpapers and themes. Typing anywhere in the panel
// goes here, and the keys that move go on to the choices.

import QtQuick
import qs.common
import qs.config

Rectangle {
    id: root

    required property var choices
    property alias text: input.text

    function take(text) {
        input.forceActiveFocus();
        input.insert(input.length, text);
    }

    implicitHeight: Config.px(38)
    radius: height / 2
    color: Qt.alpha(Config.theme.text, 0.1)
    border.color: Config.theme.accent
    border.width: input.activeFocus && choices.inPage ? 2 : 0

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.IBeamCursor
        onPressed: input.forceActiveFocus()
    }
    Icon {
        x: Config.px(12)
        anchors.verticalCenter: parent.verticalCenter
        name: "search"
        opacity: 0.7
        font.pixelSize: Config.px(18)
    }
    Input {
        id: input
        x: Config.px(38)
        width: parent.width - x - Config.px(14)
        anchors.verticalCenter: parent.verticalCenter
        activeFocusOnTab: root.choices.inPage
        selectByMouse: true
        hint: "Search"
        font.pixelSize: Config.px(13)
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape && text !== "") {
                text = "";
                event.accepted = true;
            } else if ([Qt.Key_Up, Qt.Key_Down, Qt.Key_Left, Qt.Key_Right, Qt.Key_Tab, Qt.Key_Backtab, Qt.Key_Return, Qt.Key_Enter].includes(event.key)) {
                root.choices.press(event);
            }
        }
    }
}

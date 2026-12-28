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
        id: picture
        x: Config.px(12)
        anchors.verticalCenter: parent.verticalCenter
        name: "search"
        opacity: 0.7
        font.pixelSize: Config.px(18)
    }
    TextInput {
        id: input
        x: Config.px(38)
        width: parent.width - x - Config.px(14)
        anchors.verticalCenter: parent.verticalCenter
        clip: true
        activeFocusOnTab: root.choices.inPage
        selectByMouse: true
        color: Config.theme.text
        selectionColor: Config.theme.accent
        selectedTextColor: Config.theme.background
        font.family: Config.hem.font
        font.pixelSize: Config.px(13)
        font.weight: Font.DemiBold
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape && text !== "") {
                text = "";
                event.accepted = true;
            } else if ([Qt.Key_Up, Qt.Key_Down, Qt.Key_Left, Qt.Key_Right, Qt.Key_Tab, Qt.Key_Backtab, Qt.Key_Return, Qt.Key_Enter].includes(event.key)) {
                root.choices.press(event);
            }
        }

        Label {
            visible: input.text === ""
            width: parent.width
            text: "Search"
            elide: Text.ElideRight
            opacity: 0.5
            font.pixelSize: input.font.pixelSize
        }
    }
}

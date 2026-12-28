// SPDX-License-Identifier: GPL-3.0-or-later
// A line to type in. What was typed counts after Enter, or when the keyboard goes
// somewhere else.

import QtQuick
import qs.common
import qs.config

Rectangle {
    id: root

    property string text                // what it starts with
    property string icon
    property string hint
    property bool centred: false
    property bool live: false           // text follows what is typed
    signal accepted(text: string)

    function take() {
        input.forceActiveFocus();
        input.selectAll();
    }
    function clear() {
        input.text = "";
    }

    implicitHeight: Config.px(38)
    radius: height / 2
    color: Qt.alpha(Config.theme.text, 0.1)
    border.color: Config.theme.accent
    border.width: input.activeFocus ? 2 : 0

    onTextChanged: if (input.text !== text) input.text = text

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.IBeamCursor
        onPressed: input.forceActiveFocus()
    }
    Icon {
        id: picture
        visible: name !== ""
        x: Config.px(12)
        anchors.verticalCenter: parent.verticalCenter
        name: root.icon
        opacity: 0.7
        font.pixelSize: Config.px(18)
    }
    TextInput {
        id: input
        x: picture.visible ? Config.px(38) : Config.px(root.centred ? 6 : 14)
        width: parent.width - x - Config.px(root.centred ? 6 : 14)
        anchors.verticalCenter: parent.verticalCenter
        clip: true
        activeFocusOnTab: true
        selectByMouse: true
        horizontalAlignment: root.centred ? TextInput.AlignHCenter : TextInput.AlignLeft
        color: Config.theme.text
        selectionColor: Config.theme.accent
        selectedTextColor: Config.theme.background
        font.family: Config.hem.font
        font.pixelSize: Config.px(13)
        font.weight: Font.DemiBold
        onTextChanged: if (root.live) root.text = text
        onEditingFinished: if (!root.live && text !== root.text) root.accepted(text)
        Keys.onEscapePressed: {
            text = root.live ? "" : root.text;
            focus = false;
        }

        Label {
            visible: input.text === ""
            anchors.fill: parent
            horizontalAlignment: input.horizontalAlignment
            text: root.hint
            elide: Text.ElideRight
            opacity: 0.5
            font.pixelSize: input.font.pixelSize
        }
    }
}

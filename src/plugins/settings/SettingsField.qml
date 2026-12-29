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
    Input {
        id: input
        x: picture.visible ? Config.px(38) : Config.px(root.centred ? 6 : 14)
        width: parent.width - x - Config.px(root.centred ? 6 : 14)
        anchors.verticalCenter: parent.verticalCenter
        activeFocusOnTab: true
        selectByMouse: true
        horizontalAlignment: root.centred ? TextInput.AlignHCenter : TextInput.AlignLeft
        hint: root.hint
        font.pixelSize: Config.px(13)
        onTextChanged: if (root.live) root.text = text
        onEditingFinished: if (!root.live && text !== root.text) root.accepted(text)
        onAccepted: if (root.centred) selectAll()
        Keys.onEscapePressed: {
            text = root.live ? "" : root.text;
            focus = false;
        }
    }
    // the first click on a number selects all of it, to type another
    MouseArea {
        anchors.fill: parent
        enabled: root.centred && !input.activeFocus
        cursorShape: Qt.IBeamCursor
        onPressed: root.take()
    }
}

// SPDX-License-Identifier: GPL-3.0-or-later
// A line to type in, which has the keyboard as long as it is there.

import QtQuick
import qs.common
import qs.config

Rectangle {
    id: root

    property string hint
    property bool secret: false
    signal accepted(text: string)
    signal cancelled()
    signal copied()                 // while nothing is selected here

    function take() {
        field.text = "";
        type();
    }
    // adds words where you are typing
    function insert(words) {
        const before = field.text.slice(0, field.selectionStart);
        field.remove(field.selectionStart, field.selectionEnd);
        field.insert(field.cursorPosition, (/\S$/.test(before) ? " " : "") + words);
        type();
    }
    function type() {
        field.forceActiveFocus();
    }

    implicitHeight: Config.px(38)
    radius: height / 2
    color: Qt.alpha(Config.theme.text, 0.1)

    Input {
        id: field
        anchors {
            left: parent.left
            leftMargin: Config.px(16)
            right: parent.right
            rightMargin: Config.px(16)
            verticalCenter: parent.verticalCenter
        }
        echoMode: root.secret ? TextInput.Password : TextInput.Normal
        hint: root.hint
        Component.onCompleted: forceActiveFocus()
        onAccepted: if (text !== "") root.accepted(text)
        Keys.onEscapePressed: root.cancelled()
        Keys.onPressed: event => {
            if (selectedText === "" && event.key === Qt.Key_C && (event.modifiers & ~Qt.ShiftModifier) === Qt.ControlModifier) {
                root.copied();
                event.accepted = true;
            }
        }
    }
}

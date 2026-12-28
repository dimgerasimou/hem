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

    function take() {
        field.text = "";
        field.forceActiveFocus();
    }

    implicitHeight: Config.px(38)
    radius: height / 2
    color: Qt.alpha(Config.theme.text, 0.1)

    TextInput {
        id: field
        anchors {
            left: parent.left
            leftMargin: Config.px(16)
            right: parent.right
            rightMargin: Config.px(16)
            verticalCenter: parent.verticalCenter
        }
        clip: true
        echoMode: root.secret ? TextInput.Password : TextInput.Normal
        color: Config.theme.text
        selectionColor: Config.theme.accent
        selectedTextColor: Config.theme.background
        font.family: Config.hem.font
        font.pixelSize: Config.px(14)
        font.weight: Font.DemiBold
        Component.onCompleted: forceActiveFocus()
        onAccepted: if (text !== "") root.accepted(text)
        Keys.onEscapePressed: root.cancelled()

        Label {
            visible: field.text === ""
            text: root.hint
            opacity: 0.5
            font.pixelSize: field.font.pixelSize
        }
    }
}

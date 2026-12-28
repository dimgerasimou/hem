// SPDX-License-Identifier: GPL-3.0-or-later
// A text: a command, a name or a color.

import QtQuick
import qs.config

OptionControl {
    id: root
    readonly property bool isColor: /^\^#/.test(option.schema.pattern ?? "") || option.schema.format === "color"
    readonly property bool isLong: Files.isClick(option) || /command|^set$|install|check|file/.test(option.path.join(" ")) || String(value).length > 24
    implicitWidth: Math.min(room, Config.px(isLong ? 330 : 200))
    implicitHeight: field.height

    SettingsField {
        id: field
        width: parent.width
        text: root.value ?? ""
        hint: "nothing"
        onAccepted: text => root.set(text)

        Rectangle {
            visible: root.isColor
            anchors {
                right: parent.right
                rightMargin: Config.px(9)
                verticalCenter: parent.verticalCenter
            }
            width: Config.px(20)
            height: width
            radius: width / 2
            color: root.isColor ? root.value : "transparent"
            border.color: Qt.alpha(Config.theme.text, 0.4)
            border.width: 1
        }
    }
}

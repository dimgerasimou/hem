// SPDX-License-Identifier: GPL-3.0-or-later
// Words to pick, as many as fit on a line.

import QtQuick
import Quickshell
import qs.common
import qs.config

Flow {
    id: root

    property var words: []              // each { key, title, chosen }
    property bool removable: false
    signal picked(key: var)

    spacing: Config.px(7)

    Repeater {
        model: ScriptModel {
            values: root.words
            objectProp: "key"
        }
        MouseArea {
            id: chip
            required property var modelData
            readonly property color ink: modelData.chosen ? Config.theme.background : Config.theme.text
            width: Math.min(root.width, inside.width + Config.px(26))
            height: Config.px(32)
            hoverEnabled: true
            activeFocusOnTab: true
            onClicked: root.picked(modelData.key)
            Keys.onSpacePressed: clicked(null)
            Keys.onReturnPressed: clicked(null)

            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: chip.modelData.chosen ? Config.theme.accent : Qt.alpha(Config.theme.text, chip.containsMouse ? 0.2 : 0.1)
                border.color: Config.theme.text
                border.width: chip.activeFocus ? 2 : 0
            }
            Row {
                id: inside
                x: Config.px(13)
                anchors.verticalCenter: parent.verticalCenter
                spacing: Config.px(6)
                Label {
                    width: Math.min(implicitWidth, root.width - Config.px(60))
                    text: chip.modelData.title
                    color: chip.ink
                    elide: Text.ElideRight
                    font.pixelSize: Config.px(13)
                }
                Icon {
                    visible: root.removable
                    name: "close"
                    color: chip.ink
                    font.pixelSize: Config.px(16)
                }
            }
        }
    }
}

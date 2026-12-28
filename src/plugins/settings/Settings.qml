// SPDX-License-Identifier: GPL-3.0-or-later
// The window: the pages at the side, the one that is open, and what was changed
// last.

import QtQuick
import Quickshell
import Quickshell.Io
import qs.common
import qs.config

Scope {
    IpcHandler {
        target: "settings"
        function items(list: string): void {
            Files.pluginItems = list;
        }
        function open(page: string): void {
            if (page !== "")
                side.open(page);
        }
    }

    FloatingWindow {
        id: window
        title: "hem settings"
        implicitWidth: Config.px(1080)
        implicitHeight: Config.px(720)
        minimumSize: Qt.size(Config.px(420), Config.px(320))
        // easier to read than a panel
        color: Qt.alpha(Config.theme.background, (3 + Config.theme.opacity) / 4)
        onClosed: Qt.quit()

        FocusScope {
            anchors.fill: parent
            focus: true
            Keys.onPressed: event => {
                if (!(event.modifiers & Qt.ControlModifier))
                    return;
                event.accepted = true;
                if (event.key === Qt.Key_F)
                    side.search();
                else if (event.key === Qt.Key_Z)
                    Files.undo();
                else if (event.key === Qt.Key_W || event.key === Qt.Key_Q)
                    Qt.quit();
                else
                    event.accepted = false;
            }

            // a click next to a field ends typing in it
            MouseArea {
                id: rest
                anchors.fill: parent
                onPressed: forceActiveFocus()
            }

            Rectangle {
                width: side.width
                height: parent.height
                color: Qt.alpha(Config.theme.text, 0.05)
            }
            SettingsSide {
                id: side
                height: parent.height
                small: parent.width < Config.px(760)
                Component.onCompleted: open(Quickshell.env("HEM_PAGE") || "bar")
            }
            SettingsPage {
                x: side.width
                width: parent.width - x
                height: parent.height - foot.height
                page: side.page
                typed: side.typed
            }

            Item {
                id: foot
                x: side.width
                y: parent.height - height
                width: parent.width - x
                height: Config.px(50)

                Rectangle {
                    width: parent.width
                    height: 1
                    color: Qt.alpha(Config.theme.text, 0.1)
                }
                Label {
                    anchors {
                        left: parent.left
                        leftMargin: Config.px(24)
                        right: undo.left
                        rightMargin: Config.px(12)
                        verticalCenter: parent.verticalCenter
                    }
                    text: Files.said || "Changes are saved and used at once. This line shows what was written."
                    color: Files.failed ? Config.theme.error : Config.theme.text
                    opacity: Files.said ? 0.9 : 0.6
                    elide: Text.ElideRight
                    font.pixelSize: Config.px(13)
                }
                SettingsButton {
                    id: undo
                    anchors {
                        right: parent.right
                        rightMargin: Config.px(12)
                        verticalCenter: parent.verticalCenter
                    }
                    visible: Files.canUndo
                    icon: "undo"
                    text: "Undo"
                    onClicked: Files.undo()
                }
            }
        }
    }
}

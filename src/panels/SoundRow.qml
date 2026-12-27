// SPDX-License-Identifier: GPL-3.0-or-later
// A device or a program. A right click turns it into a field for its name with
// buttons to move and hide it.

import QtQuick
import Quickshell.Services.Pipewire
import qs.common
import qs.config
import qs.services

Item {
    id: row

    required property var panel
    required property PwNode node
    property var neighbours: []         // it can move among these
    default property alias face: face.data
    readonly property bool editing: node !== null && panel.edited === node

    width: panel.across
    height: Config.px(38)

    Item {
        id: face
        anchors.fill: parent
        visible: !row.editing
        opacity: row.node && SoundList.hidden(row.node) && neighbours.includes(row.node) ? 0.45 : 1
    }
    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: row.panel.edited = row.node
    }

    // where the arrow keys are
    Rectangle {
        visible: row.panel.current === row.node && !row.editing
        anchors.fill: parent
        radius: height / 2
        color: "transparent"
        border.color: Config.theme.text
        border.width: 2
    }

    Loader {
        active: row.editing
        anchors.fill: parent
        sourceComponent: Rectangle {
            radius: height / 2
            color: Qt.alpha(Config.theme.text, 0.1)

            // typed first, so that nothing is lost by moving or hiding
            function save() {
                const typed = field.text.trim();
                if (typed !== SoundList.name(row.node))
                    SoundList.rename(row.node, typed);
            }
            function move(by) {
                const other = row.neighbours[row.neighbours.indexOf(row.node) + by];
                save();
                if (other)
                    SoundList.movePast(row.node, other);
            }
            function finish() {
                save();
                row.panel.stopEditing();
            }

            TextInput {
                id: field
                anchors {
                    left: parent.left
                    leftMargin: Config.px(16)
                    right: buttons.left
                    rightMargin: Config.px(8)
                    verticalCenter: parent.verticalCenter
                }
                clip: true
                text: SoundList.name(row.node)
                color: Config.theme.text
                selectionColor: Config.theme.accent
                selectedTextColor: Config.theme.background
                font.family: Config.hem.font
                font.pixelSize: Config.px(14)
                font.weight: Font.DemiBold
                Component.onCompleted: {
                    forceActiveFocus();
                    selectAll();
                }
                onAccepted: parent.finish()
                Keys.onEscapePressed: row.panel.stopEditing()
                Keys.onUpPressed: parent.move(-1)
                Keys.onDownPressed: parent.move(1)

                Label {
                    visible: field.text === ""
                    width: parent.width
                    text: SoundList.ownName(row.node)
                    opacity: 0.5
                    elide: Text.ElideRight
                    font.pixelSize: field.font.pixelSize
                }
            }
            Row {
                id: buttons
                anchors {
                    right: parent.right
                    rightMargin: Config.px(4)
                    verticalCenter: parent.verticalCenter
                }
                component Choice: PanelButton {
                    height: Config.px(30)
                    width: height
                }
                Choice {
                    visible: row.neighbours.indexOf(row.node) > 0
                    icon: "up"
                    onClicked: buttons.parent.move(-1)
                }
                Choice {
                    visible: row.neighbours.indexOf(row.node) >= 0 && row.neighbours.indexOf(row.node) < row.neighbours.length - 1
                    icon: "down"
                    onClicked: buttons.parent.move(1)
                }
                Choice {
                    icon: SoundList.hidden(row.node) ? "eye" : "eye-off"
                    onClicked: {
                        const node = row.node;      // the row may be gone at the end
                        buttons.parent.finish();
                        SoundList.hide(node, !SoundList.hidden(node));
                    }
                }
                Choice {
                    icon: "done"
                    onClicked: buttons.parent.finish()
                }
            }
        }
    }
}

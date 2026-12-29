// SPDX-License-Identifier: GPL-3.0-or-later
// Options that belong together, under their title. What a click does comes last
// and is folded.

import QtQuick
import qs.common
import qs.config

Column {
    id: root

    required property var section
    property bool whole: false          // the names of options with their section
    property bool open: !section.closed

    spacing: Config.px(8)
    opacity: enabled ? 1 : 0.5

    Item {
        visible: root.section.title !== "" && !root.section.closed
        width: parent.width
        height: Config.px(8)
    }
    Item {
        visible: root.section.title !== "" && !root.section.closed
        width: parent.width
        height: title.height
        Label {
            id: title
            text: root.section.title
        }
        SettingsButton {
            visible: root.section.remove !== undefined
            anchors {
                right: parent.right
                verticalCenter: parent.verticalCenter
            }
            icon: "delete"
            onClicked: root.section.remove()
        }
    }
    Label {
        visible: root.section.about !== "" && !root.section.closed
        width: parent.width
        text: root.section.about.replace(/`/g, "")
        wrapMode: Text.Wrap
        opacity: 0.65
        font.pixelSize: Config.px(13)
        font.weight: Font.Medium
    }

    Rectangle {
        visible: root.section.options.length + root.section.clicks.length > 0
        width: parent.width
        height: inside.height
        radius: Config.px(16)
        color: Qt.alpha(Config.theme.text, 0.06)

        Column {
            id: inside
            width: parent.width

            Fold {
                visible: root.section.closed
                title: root.section.title
                note: root.section.about.replace(/`/g, "")
                open: root.open
                onClicked: root.open = !root.open
            }
            Repeater {
                model: root.open ? root.section.options : []
                OptionRow {
                    required property var modelData
                    required property int index
                    width: inside.width
                    option: modelData
                    whole: root.whole
                    line: index > 0 || root.section.closed
                }
            }
            Fold {
                id: clicks
                visible: root.open && root.section.clicks.length > 0
                line: root.section.options.length > 0 || root.section.closed
                icon: "mouse"
                title: "Clicks and scrolling"
                note: {
                    const used = root.section.clicks.filter(o => Files.value(o)).length;
                    return used === 0 ? "none set" : `${used} set`;
                }
                onClicked: open = !open
            }
            Repeater {
                model: clicks.visible && clicks.open ? root.section.clicks : []
                OptionRow {
                    required property var modelData
                    width: inside.width
                    option: modelData
                }
            }
        }
    }

    component Fold: MouseArea {
        id: fold
        property string icon
        property string title
        property string note
        property bool open: false
        property bool line: false

        width: parent.width
        height: Config.px(50)
        hoverEnabled: true
        activeFocusOnTab: true
        Keys.onReturnPressed: clicked(null)
        Keys.onSpacePressed: clicked(null)

        Rectangle {
            anchors.fill: parent
            radius: Config.px(16)
            color: Qt.alpha(Config.theme.text, fold.containsMouse ? 0.06 : 0)
            border.color: Config.theme.text
            border.width: fold.activeFocus ? 2 : 0
        }
        Rectangle {
            visible: fold.line
            x: Config.px(16)
            width: parent.width - 2 * x
            height: 1
            color: Qt.alpha(Config.theme.text, 0.08)
        }
        Icon {
            id: picture
            visible: name !== ""
            x: Config.px(16)
            anchors.verticalCenter: parent.verticalCenter
            name: fold.icon
            font.pixelSize: Config.px(19)
        }
        Label {
            id: words
            x: picture.visible ? Config.px(45) : Config.px(16)
            anchors.verticalCenter: parent.verticalCenter
            text: fold.title
            font.pixelSize: Config.px(14)
        }
        Label {
            anchors {
                left: words.right
                leftMargin: Config.px(12)
                right: arrow.left
                rightMargin: Config.px(12)
                verticalCenter: parent.verticalCenter
            }
            text: fold.note
            elide: Text.ElideRight
            opacity: 0.55
            font.pixelSize: Config.px(12)
            font.weight: Font.Medium
        }
        Icon {
            id: arrow
            anchors {
                right: parent.right
                rightMargin: Config.px(14)
                verticalCenter: parent.verticalCenter
            }
            name: "expand_more"
            rotation: fold.open ? 180 : 0
            Behavior on rotation { NumberAnimation { duration: 160 } }
            font.pixelSize: Config.px(20)
        }
    }
}

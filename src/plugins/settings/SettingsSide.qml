// SPDX-License-Identifier: GPL-3.0-or-later
// The search and the list of pages.

import QtQuick
import qs.common
import qs.config

Item {
    id: root

    property bool small: false          // only the icons
    property string page: "bar"
    readonly property string typed: field.text.trim()

    function open(name) {
        if (!Files.page(name))
            return;
        field.text = "";
        movement.forward = Files.pages.findIndex(p => p.name === name) > Files.pages.findIndex(p => p.name === page);
        page = name;
    }
    function search() {
        field.take();
    }

    width: Config.px(small ? 62 : 232)

    SettingsField {
        id: field
        x: Config.px(12)
        y: Config.px(14)
        width: parent.width - 2 * x
        icon: "search"
        hint: root.small ? "" : "Search"
        live: true
    }

    QtObject {
        id: movement
        property bool ready: false
        Component.onCompleted: Qt.callLater(() => ready = true)
        readonly property bool still: !ready || Config.bar.animation === "none"
        readonly property bool fluid: Config.bar.animation === "fluid"
        readonly property bool fades: Config.bar.animation === "fade"
        property bool forward
    }

    Scroller {
        id: scroller
        y: field.y + field.height + Config.px(10)
        width: parent.width
        height: parent.height - y
        contentHeight: list.height + Config.px(14)

        Highlight {
            readonly property var at: buttons.count === 0 ? null : buttons.itemAt(Files.pages.findIndex(p => p.name === root.page))
            visible: root.typed === "" && at !== null
            x: list.x
            motion: movement
            vertical: true
            from: at ? at.y + at.height - length : 0
            length: Config.px(38)
            thickness: list.width
            corner: length / 2
        }
        Column {
            id: list
            x: Config.px(12)
            width: root.width - 2 * x
            spacing: Config.px(2)

            Repeater {
                id: buttons
                model: Files.pages
                Column {
                    id: entry
                    required property var modelData
                    required property int index
                    readonly property bool first: modelData.switches ?? false
                    readonly property bool chosen: modelData.name === root.page && root.typed === ""
                    width: list.width
                    opacity: modelData.plugin && Files.disabled.includes(modelData.name) ? 0.45 : 1

                    Label {
                        visible: entry.first
                        x: Config.px(root.small ? 6 : 12)
                        topPadding: Config.px(14)
                        bottomPadding: Config.px(6)
                        text: root.small ? "···" : "Plugins"
                        opacity: 0.6
                        font.pixelSize: Config.px(13)
                    }
                    MouseArea {
                        width: parent.width
                        height: Config.px(38)
                        hoverEnabled: true
                        activeFocusOnTab: true
                        onClicked: root.open(entry.modelData.name)
                        Keys.onReturnPressed: clicked(null)
                        Keys.onSpacePressed: clicked(null)

                        Rectangle {
                            anchors.fill: parent
                            radius: height / 2
                            color: Qt.alpha(Config.theme.text, !entry.chosen && parent.containsMouse ? 0.1 : 0)
                            border.color: Config.theme.text
                            border.width: parent.activeFocus ? 2 : 0
                        }
                        Icon {
                            id: picture
                            x: root.small ? (parent.width - width) / 2 : Config.px(12)
                            anchors.verticalCenter: parent.verticalCenter
                            name: entry.modelData.icon
                            color: entry.chosen ? Config.theme.background : Config.theme.text
                            font.pixelSize: Config.px(20)
                        }
                        Label {
                            visible: !root.small
                            x: Config.px(43)
                            width: parent.width - x - Config.px(10)
                            anchors.verticalCenter: parent.verticalCenter
                            text: entry.modelData.label ?? entry.modelData.title
                            color: picture.color
                            elide: Text.ElideRight
                            font.pixelSize: Config.px(14)
                        }
                    }
                }
            }
        }
    }
}

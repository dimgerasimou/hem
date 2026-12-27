// SPDX-License-Identifier: GPL-3.0-or-later
// The menu of a program in the tray. A menu inside it opens in its place, with
// a way back.

import QtQuick
import QtQml.Models
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs.common
import qs.config

BarPanel {
    id: window

    property var menu: null
    property var path: []           // the menus inside that are open
    readonly property int edge: Config.px(6)

    function show(button, menu) {
        window.menu = menu;
        path = [];
        toggle(button);
    }

    wanted: Qt.size(Math.max(Config.px(180), Math.min(Config.px(420), entries.widest)) + 2 * edge,
        entries.height + 2 * edge)

    QsMenuOpener {
        id: opener
        menu: window.path[window.path.length - 1] ?? window.menu
    }
    // a menu is gone once nothing has it open, and what is inside it as well
    Instantiator {
        model: [window.menu, ...window.path]
        QsMenuOpener {
            required property var modelData
            menu: modelData
        }
    }
    onOpenChanged: if (!open) forget.restart()
    Timer {
        id: forget
        interval: 500
        onTriggered: if (!window.open) window.menu = null
    }

    Column {
        id: entries
        readonly property real widest: Math.max(...Array.from(children, c => c.implicitWidth))
        x: window.edge
        y: window.edge
        width: window.wanted.width - 2 * window.edge

        Entry {
            visible: window.path.length > 0
            symbol: "chevron_left"
            text: window.path[window.path.length - 1]?.text ?? ""
            onChosen: window.path = window.path.slice(0, -1)
        }
        Repeater {
            model: opener.children
            Loader {
                id: loader
                required property QsMenuEntry modelData
                width: entries.width
                sourceComponent: modelData.isSeparator ? line : choice
                Component {
                    id: line
                    Item {
                        implicitHeight: Config.px(11)
                        Rectangle {
                            anchors.centerIn: parent
                            width: parent.width - Config.px(20)
                            height: 1
                            color: Qt.alpha(Config.theme.text, 0.15)
                        }
                    }
                }
                Component {
                    id: choice
                    Entry {
                        text: loader.modelData.text
                        enabled: loader.modelData.enabled
                        symbol: loader.modelData.checkState === Qt.Checked ? "check" : ""
                        picture: loader.modelData.icon
                        more: loader.modelData.hasChildren
                        onChosen: {
                            if (more) {
                                window.path = [...window.path, loader.modelData];
                            } else {
                                loader.modelData.triggered();
                                window.open = false;
                            }
                        }
                    }
                }
            }
        }
    }

    component Entry: MouseArea {
        id: entry
        property string text
        property string symbol
        property string picture
        property bool more: false
        signal chosen()

        implicitWidth: label.implicitWidth + Config.px(36 + (more ? 36 : 14))
        implicitHeight: Config.px(34)
        width: entries.width
        hoverEnabled: true
        opacity: enabled ? 1 : 0.45
        onClicked: chosen()

        Rectangle {
            anchors.fill: parent
            radius: Config.px(14)
            color: Config.theme.text
            opacity: entry.containsMouse && entry.enabled ? 0.13 : 0
        }
        Icon {
            x: Config.px(10)
            anchors.verticalCenter: parent.verticalCenter
            visible: name !== ""
            name: entry.symbol
            font.pixelSize: Config.px(18)
        }
        IconImage {
            x: Config.px(10)
            anchors.verticalCenter: parent.verticalCenter
            visible: entry.symbol === "" && entry.picture !== ""
            source: entry.picture
            implicitSize: Config.px(18)
            // one that is only a shape gets the colour of the text
            layer.enabled: entry.picture.includes("symbolic")
            layer.effect: MultiEffect {
                brightness: 1
                colorization: 1
                colorizationColor: Config.theme.text
            }
        }
        Label {
            id: label
            anchors.verticalCenter: parent.verticalCenter
            x: Config.px(36)
            width: entry.width - x - Config.px(entry.more ? 36 : 14)
            text: entry.text
            elide: Text.ElideRight
            font.pixelSize: Config.px(14)
        }
        Icon {
            anchors {
                right: parent.right
                rightMargin: Config.px(10)
                verticalCenter: parent.verticalCenter
            }
            visible: entry.more
            name: "chevron_right"
            font.pixelSize: Config.px(18)
        }
    }
}

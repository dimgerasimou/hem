// SPDX-License-Identifier: GPL-3.0-or-later
// A few choices next to each other, with a mark that moves to the chosen one.

import QtQuick
import qs.common
import qs.config

Rectangle {
    id: root

    required property var choices       // each { key, icon, title }
    required property string chosen
    property int focused: -1            // the one the keys are at
    signal picked(key: string)

    readonly property int at: choices.findIndex(c => c.key === chosen)
    readonly property int edge: Config.px(4)
    readonly property real each: (width - 2 * edge) / Math.max(1, choices.length)

    implicitHeight: Config.px(42)
    radius: height / 2
    color: Qt.alpha(Config.theme.text, 0.1)

    property int _before: 0
    onAtChanged: {
        movement.forward = at > _before;
        _before = at;
    }
    QtObject {
        id: movement
        property bool ready: false
        Component.onCompleted: Qt.callLater(() => ready = true)
        readonly property bool still: !ready || !root.visible || Config.bar.animation === "none"
        readonly property bool fluid: Config.bar.animation === "fluid"
        readonly property bool fades: Config.bar.animation === "fade"
        property bool forward
    }

    Highlight {
        id: mark
        visible: root.at >= 0
        x: root.edge
        y: root.edge
        motion: movement
        from: Math.max(0, root.at) * root.each
        length: root.each
        thickness: root.height - 2 * root.edge
    }
    Row {
        x: root.edge
        Repeater {
            model: root.choices
            MouseArea {
                id: choice
                required property var modelData
                required property int index
                readonly property color ink: !mark.visible ? Config.theme.text
                    : mark.tint((index + 0.5) * root.each, row.width / 2, Config.theme.text, Config.theme.background)
                width: root.each
                height: root.height
                hoverEnabled: true
                opacity: containsMouse || index === root.at || index === root.focused ? 1 : 0.75
                onClicked: root.picked(modelData.key)

                Rectangle {
                    anchors.fill: parent
                    anchors.topMargin: root.edge
                    anchors.bottomMargin: root.edge
                    visible: choice.index === root.focused
                    radius: height / 2
                    color: "transparent"
                    border.color: Config.theme.text
                    border.width: 2
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 2
                        radius: height / 2
                        color: "transparent"
                        border.color: Config.theme.background
                        border.width: 2
                    }
                }
                Row {
                    id: row
                    x: Math.round((parent.width - width) / 2)
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Config.px(7)
                    Icon {
                        visible: name !== ""
                        name: choice.modelData.icon
                        color: choice.ink
                        font.pixelSize: Config.px(19)
                    }
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, choice.width - Config.px(choice.modelData.icon ? 40 : 14))
                        text: choice.modelData.title
                        color: choice.ink
                        elide: Text.ElideRight
                        font.pixelSize: Config.px(13)
                    }
                }
            }
        }
    }
}

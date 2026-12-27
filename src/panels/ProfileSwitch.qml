// SPDX-License-Identifier: GPL-3.0-or-later
// The power profiles, with a mark that moves to the chosen one.

import QtQuick
import qs.common
import qs.config
import qs.services

Rectangle {
    id: root

    readonly property var all: Power.profiles
    readonly property int chosen: all.indexOf(Power.wanted || Power.profile)
    readonly property int edge: Config.px(4)
    readonly property real each: (width - 2 * edge) / Math.max(1, all.length)

    implicitHeight: Config.px(42)
    radius: height / 2
    color: Qt.alpha(Config.theme.text, 0.1)

    property int _before: 0
    onChosenChanged: {
        movement.forward = chosen > _before;
        _before = chosen;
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
        visible: root.chosen >= 0
        x: root.edge
        y: root.edge
        motion: movement
        from: Math.max(0, root.chosen) * root.each
        length: root.each
        thickness: root.height - 2 * root.edge
    }
    Row {
        x: root.edge
        Repeater {
            model: root.all
            MouseArea {
                id: choice
                required property string modelData
                required property int index
                readonly property color ink: !mark.visible ? Config.theme.text
                    : mark.tint((index + 0.5) * root.each, row.width / 2, Config.theme.text, Config.theme.background)
                width: root.each
                height: root.height
                hoverEnabled: true
                opacity: containsMouse || index === root.chosen ? 1 : 0.75
                onClicked: Power.setProfile(modelData)

                Row {
                    id: row
                    x: Math.round((parent.width - width) / 2)
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Config.px(7)
                    Icon {
                        name: Icons.profile(choice.modelData)
                        color: choice.ink
                        font.pixelSize: Config.px(19)
                    }
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, choice.width - Config.px(40))
                        text: Power.profileName(choice.modelData)
                        color: choice.ink
                        elide: Text.ElideRight
                        font.pixelSize: Config.px(13)
                    }
                }
            }
        }
    }
}

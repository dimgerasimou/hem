// SPDX-License-Identifier: GPL-3.0-or-later
// Who uses the microphone and the screen. A click on a program mutes the
// microphone only for it.

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.common
import qs.config
import qs.panels
import qs.services

PanelContent {
    id: panel

    readonly property int across: Config.px(300)

    Column {
        visible: Privacy.listeners.length > 0
        spacing: Config.px(6)

        PanelHeading { text: "Microphone" }
        Repeater {
            model: ScriptModel { values: Privacy.listeners }
            PanelButton {
                required property PwNode modelData
                readonly property bool muted: modelData?.audio?.muted ?? false
                width: panel.across
                longest: width - Config.px(54)
                icon: muted ? "microphone-off" : "microphone"
                text: (modelData ? Privacy.name(modelData) : "") + (muted ? " · muted" : "")
                opacity: muted ? 0.65 : 1
                onClicked: modelData.audio.muted = !muted
            }
        }
    }
    PanelButton {
        visible: Privacy.listeners.length > 0
        width: panel.across
        centred: true
        chosen: Audio.input.muted
        text: Audio.input.muted ? "Turn the microphone on" : "Mute it for all"
        onClicked: Audio.input.toggleMute()
        Rectangle {
            anchors.fill: parent
            z: -1
            radius: height / 2
            color: Qt.alpha(Config.theme.text, 0.1)
        }
    }
    Column {
        visible: Privacy.screenShared
        spacing: Config.px(6)

        PanelHeading { text: "Screen" }
        Repeater {
            model: ScriptModel { values: Privacy.viewers }
            Entry {
                required property PwNode modelData
                text: modelData ? Privacy.name(modelData) : ""
            }
        }
        Entry {
            visible: Privacy.viewers.length === 0
            text: "Shared with a program"
        }
    }
    Label {
        visible: Privacy.listeners.length === 0 && !Privacy.screenShared
        width: panel.across
        horizontalAlignment: Text.AlignHCenter
        text: "Nothing uses the microphone or the screen"
        wrapMode: Text.Wrap
        opacity: 0.65
    }

    component Entry: Item {
        id: entry
        property alias text: label.text
        width: panel.across
        height: Config.px(38)
        Icon {
            id: picture
            x: Config.px(12)
            anchors.verticalCenter: parent.verticalCenter
            name: "screen_share"
            font.pixelSize: Config.px(20)
        }
        Label {
            id: label
            x: picture.x + picture.width + Config.px(10)
            width: parent.width - x - Config.px(12)
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            font.pixelSize: Config.px(14)
        }
    }
}

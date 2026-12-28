// SPDX-License-Identifier: GPL-3.0-or-later
// The card with the question and the line to type in.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.config
import qs.panels
import qs.plugins
import qs.services

PanelWindow {
    id: window

    readonly property var options: Plugins.options.password
    readonly property int edge: Config.px(24)

    anchors {
        top: Placement.at(options, "top")
        bottom: Placement.at(options, "bottom")
        left: Placement.at(options, "left")
        right: Placement.at(options, "right")
    }
    margins {
        top: options.distance
        bottom: options.distance
        left: options.distance
        right: options.distance
    }
    // It keeps one size, because the compositor can't resize it smoothly.
    implicitWidth: Config.px(400)
    implicitHeight: Config.px(480)
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    mask: Region { item: card }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "hem-password-card"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    BackgroundEffect.blurRegion: Config.hem.blur ? blur : null
    Region {
        id: blur
        item: card
        radius: card.radius
    }

    Connections {
        target: Authentication
        function onEmptied() { field.empty(); }
        function onRefused() {
            field.empty();
            if (Config.bar.animation !== "none")
                shake.restart();
        }
    }
    Component.onCompleted: Locks.refresh()

    Spring {
        id: tall
        still: Config.bar.animation === "none" || !window.backingWindowVisible
        stiffness: 500
        target: inside.height + 2 * window.edge
    }

    Glass {
        id: card
        y: Placement.at(window.options, "top") ? 0
            : Placement.at(window.options, "bottom") ? parent.height - height : (parent.height - height) / 2
        width: parent.width
        height: tall.value
        radius: Config.px(26)
        clip: true

        Column {
            id: inside
            x: window.edge
            y: window.edge
            width: parent.width - 2 * x
            spacing: Config.px(14)

            MediaPicture {
                readonly property string found: Authentication.program === "" ? "" : Quickshell.iconPath(Authentication.program, true)
                anchors.horizontalCenter: parent.horizontalCenter
                size: Config.px(56)
                radius: Config.px(18)
                color: symbol ? Qt.alpha(Config.theme.accent, 0.2) : "transparent"
                symbol: found === "" ? "lock" : ""
                source: found
            }
            Label {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: Authentication.message
                wrapMode: Text.Wrap
                maximumLineCount: 6
                elide: Text.ElideRight
            }
            Label {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: Authentication.action
                elide: Text.ElideMiddle
                opacity: 0.5
                font.pixelSize: Config.px(12)
            }

            Rectangle {
                id: line
                property real shift: 0
                width: parent.width
                height: Config.px(44)
                radius: height / 2
                color: Qt.alpha(Config.theme.text, 0.1)
                border.color: Authentication.wrong && !Authentication.checking ? Config.theme.error : Config.theme.accent
                border.width: 2
                transform: Translate { x: line.shift }

                SequentialAnimation {
                    id: shake
                    loops: 2
                    NumberAnimation { target: line; property: "shift"; to: Config.px(7); duration: 50 }
                    NumberAnimation { target: line; property: "shift"; to: Config.px(-7); duration: 90 }
                    NumberAnimation { target: line; property: "shift"; to: 0; duration: 50 }
                }

                TextInput {
                    id: field
                    function empty() {
                        text = "";
                        forceActiveFocus();
                    }
                    anchors {
                        left: parent.left
                        leftMargin: Config.px(18)
                        right: hints.left
                        rightMargin: Config.px(8)
                        verticalCenter: parent.verticalCenter
                    }
                    clip: true
                    focus: true
                    readOnly: Authentication.checking
                    opacity: Authentication.checking ? 0.5 : 1
                    echoMode: Authentication.hidden ? TextInput.Password : TextInput.Normal
                    passwordCharacter: "●"
                    color: Config.theme.text
                    selectionColor: Config.theme.accent
                    selectedTextColor: Config.theme.background
                    font.family: Config.hem.font
                    font.pixelSize: Config.px(15)
                    font.weight: Font.DemiBold
                    onAccepted: Authentication.answer(text)
                    Keys.onEscapePressed: Authentication.cancel()
                    Keys.onReleased: event => {
                        if (event.key === Qt.Key_CapsLock)
                            Locks.refresh();
                    }

                    Label {
                        readonly property var person: Authentication.people[Authentication.person]
                        visible: field.text === ""
                        width: parent.width
                        text: Authentication.wants === "Password" && person && !person.known ? `Password of ${person.name}` : Authentication.wants
                        elide: Text.ElideRight
                        opacity: 0.5
                    }
                }
                Row {
                    id: hints
                    anchors {
                        right: parent.right
                        rightMargin: Config.px(16)
                        verticalCenter: parent.verticalCenter
                    }
                    spacing: Config.px(8)
                    Icon {
                        visible: Locks.on.caps ?? false
                        name: "caps"
                        color: Config.theme.warning
                        font.pixelSize: Config.px(20)
                    }
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Config.nameOf(Compositor.language).slice(0, 2).toUpperCase()
                        opacity: 0.6
                        font.pixelSize: Config.px(13)
                    }
                }
            }

            Label {
                visible: text !== ""
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: Authentication.said
                color: Authentication.wrong ? Config.theme.error : Config.theme.text
                wrapMode: Text.Wrap
                maximumLineCount: 4
                opacity: Authentication.checking ? 0.5 : 1
                elide: Text.ElideRight
                font.pixelSize: Config.px(13)
            }
            PanelButton {
                visible: Authentication.people.length > 1
                anchors.horizontalCenter: parent.horizontalCenter
                implicitHeight: Config.px(32)
                icon: "person"
                text: Authentication.people[Authentication.person]?.name ?? ""
                onClicked: Authentication.choose((Authentication.person + 1) % Authentication.people.length)
            }

            Row {
                id: buttons
                width: parent.width
                spacing: Config.px(8)
                component Button: PanelButton {
                    width: (buttons.width - buttons.spacing) / 2
                    centred: true
                    Rectangle {
                        anchors.fill: parent
                        z: -1
                        radius: height / 2
                        color: Qt.alpha(Config.theme.text, 0.1)
                    }
                }
                Button {
                    text: "Cancel"
                    onClicked: Authentication.cancel()
                }
                Button {
                    text: Authentication.checking ? "Checking" : "Continue"
                    chosen: true
                    opacity: Authentication.checking ? 0.6 : 1
                    onClicked: Authentication.answer(field.text)
                }
            }
        }
    }
}

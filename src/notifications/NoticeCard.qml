// SPDX-License-Identifier: GPL-3.0-or-later
// One notification. A click goes to what it is about, a right click or the
// cross removes it.

import QtQuick
import Quickshell
import qs.common
import qs.config
import qs.panels
import qs.services

MouseArea {
    id: card

    required property var entry
    property bool backed: false         // it lies on something of its own
    property bool typing: false
    readonly property int edge: Config.px(14)
    readonly property string app: entry.app.charAt(0).toUpperCase() + entry.app.slice(1)
    readonly property bool answerable: entry.live?.hasInlineReply ?? false
    readonly property var buttons: entry.actions.filter(a => a.identifier !== "default" && a.text !== "")
    readonly property bool wordy: entry.body !== ""

    implicitHeight: inside.implicitHeight + 2 * edge
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    onClicked: event => {
        if (event.button === Qt.RightButton)
            Notifications.remove(entry);
        else
            Notifications.open(entry);
    }

    Rectangle {
        anchors.fill: parent
        radius: Config.px(18)
        color: Qt.alpha(Config.theme.text, (card.backed ? 0.07 : 0) + (card.containsMouse ? 0.05 : 0))
        Behavior on color { ColorAnimation { duration: 150 } }
    }

    // its picture, the icon of its program, or a bell
    MediaPicture {
        id: picture
        readonly property string icon: card.entry.icon
            || (DesktopEntries.heuristicLookup(card.entry.desktop || card.entry.app)?.icon ?? "")
        x: card.edge
        y: card.edge
        size: Config.px(42)
        radius: Config.px(12)
        color: symbol ? Qt.alpha(card.entry.urgent ? Config.theme.error : Config.theme.text, 0.13) : "transparent"
        symbol: card.entry.symbol || source !== "" ? card.entry.symbol : (card.entry.urgent ? "priority_high" : "bell")
        source: card.entry.symbol ? "" : card.entry.image || (/^(\/|file:)/.test(icon) ? icon : icon === "" ? "" : Quickshell.iconPath(icon, true))
    }

    Column {
        id: inside
        x: picture.x + picture.width + Config.px(12)
        y: card.edge
        width: card.width - x - card.edge
        spacing: Config.px(2)

        Label {
            width: parent.width - Config.px(22)
            text: (card.app !== "" ? `${card.app} · ` : "") + Notifications.ago(card.entry)
            color: card.entry.urgent ? Config.theme.error : Config.theme.text
            opacity: card.entry.urgent ? 1 : 0.65
            elide: Text.ElideRight
            font.pixelSize: Config.px(12)
        }
        Label {
            width: parent.width
            text: card.entry.title
            elide: Text.ElideRight
            maximumLineCount: card.wordy ? 1 : 3
            wrapMode: card.wordy ? Text.NoWrap : Text.Wrap
        }
        Label {
            visible: card.wordy
            width: parent.width
            text: card.entry.body
            textFormat: Text.StyledText
            opacity: 0.8
            elide: Text.ElideRight
            maximumLineCount: 4
            wrapMode: Text.Wrap
            linkColor: Config.theme.accent
            font.pixelSize: Config.px(14)
            font.weight: Font.Medium
            onLinkActivated: link => Quickshell.execDetached(["xdg-open", link])
        }

        // how far it is
        Item {
            visible: card.entry.value >= 0
            width: parent.width
            height: Config.px(14)
            LevelBar {
                anchors.bottom: parent.bottom
                width: parent.width
                part: card.entry.value / 100
            }
        }

        Item {
            visible: actions.visible || card.typing
            width: 1
            height: Config.px(6)
        }
        Flow {
            id: actions
            visible: !card.typing && (card.answerable || card.entry.code !== "" || card.buttons.length > 0)
            width: parent.width
            spacing: Config.px(6)

            component Button: PanelButton {
                implicitHeight: Config.px(32)
                longest: actions.width - Config.px(28)
                Rectangle {
                    anchors.fill: parent
                    z: -1
                    radius: height / 2
                    color: Qt.alpha(Config.theme.text, 0.1)
                }
            }
            Button {
                visible: card.entry.code !== ""
                chosen: true
                text: `Copy ${card.entry.code}`
                onClicked: Notifications.copyCode(card.entry)
            }
            Button {
                visible: card.answerable
                text: "Reply"
                onClicked: card.typing = true
            }
            Repeater {
                model: card.buttons
                Button {
                    required property var modelData
                    text: modelData.text
                    onClicked: {
                        const entry = card.entry;
                        modelData.invoke();
                        if (entry.showing)
                            Notifications.putAway(entry);
                    }
                }
            }
        }
        Loader {
            active: card.typing
            visible: active
            width: parent.width
            sourceComponent: PanelField {
                hint: card.entry.live?.inlineReplyPlaceholder || "Reply"
                onAccepted: text => {
                    card.typing = false;
                    Notifications.reply(card.entry, text);
                }
                onCancelled: card.typing = false
            }
        }
    }

    PanelButton {
        anchors {
            right: parent.right
            top: parent.top
            margins: Config.px(7)
        }
        implicitHeight: Config.px(28)
        icon: "close"
        opacity: card.containsMouse || containsMouse ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 120 } }
        onClicked: Notifications.remove(card.entry)
        picture.font.pixelSize: Config.px(16)
    }
}

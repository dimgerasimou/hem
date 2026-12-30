// SPDX-License-Identifier: GPL-3.0-or-later
// One thing in the conversation.

import QtQuick
import Quickshell
import qs.common
import qs.config
import qs.panels

Column {
    id: root

    required property var modelData
    readonly property string kind: modelData.kind
    readonly property bool isLast: Assistant.entries[Assistant.entries.length - 1] === modelData
    readonly property var links: Array.from(modelData.links).concat(kind !== "answer" ? []
        : parts(modelData.text).map(p => p.code ? "" : p.text).join("\n").match(/https?:\/\/[^\s)>\]"'`*]+/g) ?? [])
        .map(l => l.replace(/[.,;:!?]+$/, "")).filter((l, i, all) => all.indexOf(l) === i).slice(0, 5)
    readonly property int edge: Config.px(6)

    spacing: Config.px(8)

    // the line below keeps the keyboard, and copies what is selected here
    component Said: TextEdit {
        readOnly: true
        activeFocusOnPress: false
        selectByMouse: true
        color: Config.theme.text
        selectionColor: Config.theme.accent
        selectedTextColor: Config.theme.background
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
        font.family: Config.hem.font
        font.pixelSize: Config.px(15)
        font.weight: Font.Medium
        onSelectedTextChanged: if (selectedText !== "") Assistant.select(this)
        HoverHandler { cursorShape: Qt.IBeamCursor }
    }
    component CopyButton: PanelButton {
        id: copy
        property string what
        property bool done: false
        icon: done ? "check" : "content_copy"
        onClicked: {
            Assistant.copy(what);
            done = true;
            back.restart();
        }
        Timer {
            id: back
            interval: 1500
            onTriggered: copy.done = false
        }
    }

    // Pictures and HTML could load something from the web, so they stay text, and links
    // become buttons below, which show where they really go.
    function safe(text) {
        return text.replace(/\[([^\]\n]*)\]\(https?:[^)\s]*[^)\n]*\)/g, "$1").replace(/(https?:|www|@)/g, "$1\u200b").replace(/<(?=[a-z\/!?])/gi, "<\u200b").replace(/!\[/g, "!\u200b[")
            .replace(/^#+\s+(.*?)\s*$/gm, (_, title) => `**${title.replace(/\*\*/g, "")}**\n`)
            .replace(/\n\s*\n(?=\S)(?!([-*+>|]|\d+[.)])\s)/g, "\n\n&nbsp;\n\n");       // Qt leaves no room between paragraphs
    }

    // { code, text } for every piece of code and what is between them
    function parts(text) {
        return text.split(/^[ \t]*```.*$\n?/m).map((part, i) => ({ code: i % 2 === 1, text: part.replace(/^\n+|\s+$/g, "") }));
    }

    Loader {
        active: root.kind === "question"
        visible: active
        anchors.right: parent.right
        sourceComponent: Rectangle {
            width: asked.width + Config.px(32)
            height: asked.height + Config.px(16)
            radius: Math.min(height / 2, Config.px(18))
            color: Config.theme.accent
            Said {
                id: asked
                anchors.centerIn: parent
                width: Math.min(implicitWidth, root.width * 0.85 - Config.px(32))
                text: root.modelData.text
                color: Config.theme.background
                selectionColor: Config.theme.background
                selectedTextColor: Config.theme.accent
                font.pixelSize: Config.px(14)
                font.weight: Font.DemiBold
            }
        }
    }

    Loader {
        active: root.kind === "tool" || root.kind === "note"
        visible: active
        x: root.edge
        sourceComponent: Row {
            spacing: Config.px(8)
            opacity: root.modelData.online ? 1 : 0.6
            Icon {
                id: sign
                name: root.kind === "note" ? "info" : root.modelData.online ? "public" : "search"
                color: root.modelData.online ? Config.theme.accent : Config.theme.text
                font.pixelSize: Config.px(18)
            }
            Said {
                topPadding: Config.px(2)
                width: Math.min(implicitWidth, root.width - sign.width - parent.spacing - 2 * root.edge)
                text: root.kind === "note" ? root.safe(root.modelData.text) : root.modelData.text
                textFormat: root.kind === "note" ? Text.MarkdownText : Text.PlainText
                font.pixelSize: Config.px(13)
            }
        }
    }

    // what it thought, on a click
    Loader {
        active: root.kind === "thought"
        visible: active
        x: root.edge
        sourceComponent: Column {
            id: thought
            property bool unfolded: false
            readonly property bool goesOn: Assistant.thinking && root.isLast
            spacing: Config.px(6)
            opacity: 0.6
            MouseArea {
                width: head.width
                height: head.height
                cursorShape: Qt.PointingHandCursor
                onClicked: thought.unfolded = !thought.unfolded
                Row {
                    id: head
                    spacing: Config.px(8)
                    Icon {
                        name: "neurology"
                        font.pixelSize: Config.px(18)
                    }
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        text: thought.goesOn ? `Thinking… ${root.modelData.seconds} s` : `Thought for ${root.modelData.seconds} s`
                        font.pixelSize: Config.px(13)
                    }
                    Icon {
                        name: thought.unfolded ? "expand_less" : "expand_more"
                        font.pixelSize: Config.px(18)
                    }
                }
            }
            Said {
                visible: thought.unfolded
                width: root.width - 2 * root.edge
                text: root.modelData.text.trim()
                font.pixelSize: Config.px(13)
            }
        }
    }

    Loader {
        active: root.kind === "answer"
        visible: active
        x: root.edge
        width: parent.width - 2 * x
        sourceComponent: Column {
            id: answer
            readonly property var parts: root.parts(root.modelData.text)
            spacing: Config.px(8)
            Repeater {
                model: answer.parts.length      // the ones before the last stay as they are
                Rectangle {
                    id: part
                    required property int index
                    readonly property bool code: answer.parts[index]?.code ?? false
                    readonly property string text: answer.parts[index]?.text ?? ""
                    visible: text !== ""
                    width: answer.width
                    height: words.height + 2 * words.y
                    radius: Config.px(14)
                    color: Qt.alpha(Config.theme.text, code ? 0.08 : 0)
                    Said {
                        id: words
                        x: part.code ? Config.px(14) : 0
                        y: part.code ? Config.px(11) : 0
                        width: parent.width - 2 * x - (part.code ? copy.width : 0)
                        text: part.code ? part.text : root.safe(part.text)
                        textFormat: part.code ? Text.PlainText : Text.MarkdownText
                        font.family: part.code ? "monospace" : Config.hem.font
                        font.pixelSize: Config.px(part.code ? 14 : 15)
                    }
                    CopyButton {
                        id: copy
                        visible: part.code
                        what: part.text
                        anchors {
                            right: parent.right
                            rightMargin: Config.px(3)
                            top: parent.top
                            topMargin: Config.px(2)
                        }
                    }
                }
            }
        }
    }

    Flow {
        visible: root.links.length > 0 || whole.wanted
        x: root.edge
        width: parent.width - 2 * x
        spacing: Config.px(6)
        CopyButton {
            id: whole
            readonly property bool wanted: root.kind === "answer" && !(root.isLast && Assistant.writing)
            visible: wanted
            implicitHeight: Config.px(30)
            opacity: 0.6
            what: root.modelData.text
        }
        Repeater {
            model: root.links
            PanelButton {
                required property string modelData
                implicitHeight: Config.px(30)
                icon: "link"
                text: modelData.replace(/^https?:\/\/(www\.)?/, "").split("/")[0]
                onClicked: Quickshell.execDetached(["xdg-open", modelData])
            }
        }
    }

    Loader {
        active: root.kind === "action"
        visible: active
        width: parent.width
        sourceComponent: Rectangle {
            height: wants.height + Config.px(26)
            radius: Config.px(18)
            color: Qt.alpha(Config.theme.text, 0.07)
            Column {
                id: wants
                x: Config.px(16)
                y: Config.px(13)
                width: parent.width - 2 * x
                spacing: Config.px(8)
                Said {
                    width: parent.width
                    text: root.modelData.text
                    font.weight: Font.DemiBold
                }
                // all of it, however long, as this is what will run
                Said {
                    width: parent.width
                    text: root.modelData.command
                    opacity: 0.75
                    wrapMode: Text.WrapAnywhere
                    font.family: "monospace"
                    font.pixelSize: Config.px(13)
                }
                Row {
                    visible: root.modelData.state === ""
                    anchors.right: parent.right
                    spacing: Config.px(8)
                    PanelButton {
                        implicitHeight: Config.px(36)
                        text: "Don't"
                        onClicked: Assistant.refuse()
                    }
                    PanelButton {
                        implicitHeight: Config.px(36)
                        text: "Do it"
                        chosen: true
                        onClicked: Assistant.allow()
                    }
                }
                Row {
                    visible: root.modelData.state !== ""
                    spacing: Config.px(6)
                    opacity: 0.6
                    Icon {
                        name: root.modelData.state === "yes" ? "check" : "close"
                        font.pixelSize: Config.px(18)
                    }
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.modelData.state === "yes" ? "Allowed" : "Not done"
                        font.pixelSize: Config.px(13)
                    }
                }
            }
        }
    }
}

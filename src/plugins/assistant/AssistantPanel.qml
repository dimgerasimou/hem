// SPDX-License-Identifier: GPL-3.0-or-later
// The conversation, and a line to ask.

import QtQuick
import Quickshell
import qs.common
import qs.config
import qs.panels
import qs.plugins

PanelContent {
    id: panel

    readonly property var screen: QsWindow.window?.screen
    readonly property int across: Math.min(Config.px(Plugins.options.assistant.width), (screen?.width ?? 1920) - Config.px(120))
    readonly property int tallest: Math.min(Config.px(Plugins.options.assistant.height), (screen?.height ?? 1080) - Config.px(180))

    function reset() {
        Assistant.prepare();
        Dictation.look();
        talk.follow = true;
        talk.end();
        Qt.callLater(field.type);
    }

    onOpenChanged: if (!open) Dictation.cancel()

    Connections {
        target: Dictation
        enabled: panel.open
        function onHeard(text) {
            field.insert(text);
        }
    }

    Shortcut {
        enabled: panel.open && Assistant.asking !== null
        sequences: ["Ctrl+Return", "Ctrl+Enter"]
        onActivated: Assistant.allow()
    }

    Scroller {
        id: talk

        property bool follow: true      // stays at the end, unless you scrolled up
        function end() {
            if (follow)
                toEnd();
        }

        visible: Assistant.entries.length > 0
        width: panel.across
        height: Math.min(contentHeight, panel.tallest)
        contentHeight: inside.height
        onContentHeightChanged: end()
        onHeightChanged: end()
        onScrolled: follow = goal > farthest - Config.px(20)

        Column {
            id: inside
            width: parent.width - Config.px(12)     // beside the bar
            spacing: Config.px(12)

            Repeater {
                model: ScriptModel { values: Assistant.entries }
                AssistantEntry {
                    width: inside.width
                }
            }

            Label {
                visible: Assistant.busy && !Assistant.writing
                    && !(Assistant.thinking && Assistant.entries[Assistant.entries.length - 1].kind === "thought")
                x: Config.px(6)
                text: Assistant.slow ? "Loading the model…" : Assistant.thinking ? "Thinking…" : "Reading…"
                font.pixelSize: Config.px(13)
                opacity: 0.6
                SequentialAnimation on opacity {
                    running: parent.visible && panel.open
                    loops: Animation.Infinite
                    NumberAnimation { to: 0.25; duration: 700; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 0.6; duration: 700; easing.type: Easing.InOutSine }
                }
            }
        }
    }

    Row {
        id: line
        spacing: Config.px(6)

        PanelField {
            id: field
            width: panel.across - Array.from(line.children).reduce((sum, c) => sum + (c !== field && c.visible ? c.width + line.spacing : 0), 0)
            hint: Dictation.listening ? "Listening…"
                : Dictation.writing ? "Writing it down…"
                : Assistant.asking ? "Ctrl+Enter does it, or ask something else"
                : Assistant.entries.length > 0 ? "Ask something more" : "Ask about this computer"
            onAccepted: text => {
                talk.follow = true;
                if (Assistant.send(text))
                    take();
            }
            onCancelled: panel.done()
            onCopied: Assistant.copySelected()
        }
        PanelButton {
            visible: Dictation.installed
            icon: "microphone"
            chosen: Dictation.listening
            opacity: Dictation.writing ? 0.4 : 1
            onClicked: {
                field.type();
                Dictation.listening ? Dictation.finish() : Dictation.start();
            }
        }
        PanelButton {
            icon: "neurology"
            chosen: Assistant.thinks
            opacity: chosen ? 1 : 0.6
            onClicked: Assistant.thinks = !Assistant.thinks
        }
        PanelButton {
            visible: Tools.web !== ""
            icon: Assistant.online ? "public" : "public_off"
            chosen: Assistant.online
            onClicked: Assistant.online = !Assistant.online
        }
        PanelButton {
            visible: Assistant.busy
            icon: "stop"
            onClicked: Assistant.stop()
        }
        PanelButton {
            visible: !Assistant.busy && Assistant.entries.length > 0
            icon: "add_comment"
            onClicked: {
                Assistant.clear();
                field.take();
            }
        }
    }

    Label {
        visible: Dictation.problem !== ""
        x: Config.px(16)
        width: panel.across - 2 * x
        text: Dictation.problem
        wrapMode: Text.Wrap
        opacity: 0.6
        font.pixelSize: Config.px(12)
    }
}

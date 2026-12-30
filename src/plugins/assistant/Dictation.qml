// SPDX-License-Identifier: GPL-3.0-or-later
// Speaking instead of typing, through a program that writes down what you say.

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.plugins

Singleton {
    id: root

    readonly property var options: Plugins.options.assistant.dictation
    property bool installed: false
    property bool listening: false
    property bool writing: false        // you are done, the text isn't there yet
    property string problem: ""
    signal heard(text: string)

    function look() {
        problem = "";
        finder.running = true;
    }
    function start() {
        if (listening || starter.running || writer.running)
            return;
        problem = "";
        listening = true;
        starter.running = true;
    }
    function finish() {
        if (!listening)
            return;
        listening = false;
        writing = true;
        if (!starter.running)
            writer.running = true;
    }
    function cancel() {
        if (listening)
            Quickshell.execDetached(["sh", "-c", options.cancel]);
        listening = false;
        writing = false;
    }

    function _failed(text) {
        listening = false;
        writing = false;
        problem = text.trim().split("\n").pop().replace(/^\w+: /, "") || "The dictation didn't work.";
    }

    Process {
        id: finder
        command: ["sh", "-c", 'command -v "${1%% *}"', "sh", root.options.start]
        onExited: code => root.installed = code === 0
    }
    Process {
        id: starter
        command: ["sh", "-c", root.options.start]
        stderr: StdioCollector { id: startError }
        onExited: code => {
            if (code !== 0) {
                if (root.listening || root.writing)
                    root._failed(startError.text);
            } else if (root.writing) {
                writer.running = true;
            } else if (!root.listening) {
                Quickshell.execDetached(["sh", "-c", root.options.cancel]);
            }
        }
    }
    Process {
        id: writer
        command: ["sh", "-c", root.options.finish]
        stdout: StdioCollector { id: text }
        stderr: StdioCollector { id: writeError }
        onExited: code => {
            if (!root.writing)
                return;
            if (code !== 0)
                return root._failed(writeError.text);
            root.writing = false;
            root.heard(text.text.trim().replace(/\s+/g, " "));
        }
    }
}

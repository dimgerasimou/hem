// SPDX-License-Identifier: GPL-3.0-or-later
// One of what a command lists, or a text if it lists nothing.

import QtQuick
import Quickshell.Io
import qs.config

OptionControl {
    id: root
    property var all: []
    implicitWidth: room
    implicitHeight: shown.height

    // it knows the other options of the file as variables
    Process {
        running: true
        command: ["sh", "-c", root.option.schema.choices]
        environment: Object.fromEntries(Object.entries(root.option.file.values)
            .filter(([, value]) => typeof value !== "object").map(([key, value]) => [key, String(value)]))
        stdout: StdioCollector {
            onStreamFinished: root.all = text.split("\n").filter(l => l !== "")
        }
    }

    Loader {
        id: shown
        sourceComponent: root.all.length > 0 ? chips : field
    }
    Component {
        id: chips
        Chips {
            width: root.room
            // also what is set, if it isn't there any more
            words: [...root.all, ...root.all.includes(root.value) ? [] : [root.value]]
                .map(e => ({ key: e, title: e, chosen: e === root.value }))
            onPicked: key => root.set(key)
        }
    }
    Component {
        id: field
        SettingsField {
            width: Math.min(root.room, Config.px(330))
            text: root.value
            onAccepted: text => root.set(text)
        }
    }
}

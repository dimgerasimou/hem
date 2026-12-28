// SPDX-License-Identifier: GPL-3.0-or-later
// A list of texts or numbers, with a field to add one.

import QtQuick
import qs.config

OptionControl {
    id: root
    readonly property bool numbers: option.schema.items.type !== "string"
    readonly property var entries: Array.from(value)
    // the same text can be there twice
    readonly property var keys: entries.map((e, i) => `${e}\n${entries.slice(0, i).filter(o => o === e).length}`)
    implicitWidth: room
    implicitHeight: column.height

    Column {
        id: column
        width: root.room
        spacing: Config.px(8)
        Chips {
            visible: words.length > 0
            width: parent.width
            removable: true
            words: root.entries.map((e, i) => ({ key: root.keys[i], title: String(e), chosen: false,
                moves: (root.option.schema.ordered ?? false) && root.entries.length > 1 }))
            onPicked: key => root.set(root.entries.filter((_, i) => root.keys[i] !== key))
            onOrdered: keys => root.set(keys.map(key => root.entries[root.keys.indexOf(key)]))
        }
        SettingsField {
            width: Math.min(root.room, Config.px(260))
            icon: "add"
            hint: root.numbers ? "Add a number" : "Add one"
            onAccepted: text => {
                if (text !== "" && root.set([...root.entries, root.numbers ? Number(text) : text]))
                    clear();
            }
        }
    }
}

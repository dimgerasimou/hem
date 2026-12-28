// SPDX-License-Identifier: GPL-3.0-or-later
// A list of texts or numbers, with a field to add one.

import QtQuick
import qs.config

OptionControl {
    id: root
    readonly property bool numbers: option.schema.items.type !== "string"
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
            words: Array.from(root.value).map((e, i) => ({ key: i, title: String(e), chosen: false }))
            onPicked: at => root.set(Array.from(root.value).filter((_, i) => i !== at))
        }
        SettingsField {
            width: Math.min(root.room, Config.px(260))
            icon: "add"
            hint: root.numbers ? "Add a number" : "Add one"
            onAccepted: text => {
                if (text !== "" && root.set([...Array.from(root.value), root.numbers ? Number(text) : text]))
                    clear();
            }
        }
    }
}

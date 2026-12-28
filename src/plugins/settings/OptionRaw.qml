// SPDX-License-Identifier: GPL-3.0-or-later
// A list with lists in it, written as in the file.

import QtQuick
import qs.config
import "../../config/edit.js" as Edit
import "../../config/toml.js" as TomlLibrary

OptionControl {
    id: root
    implicitWidth: room
    implicitHeight: field.height

    SettingsField {
        id: field
        width: root.room
        text: Edit.toml(root.value)
        onAccepted: text => {
            let value;
            try {
                value = TomlLibrary.Toml.parse(`it = ${text}`).it;
            } catch (e) {
                root.mistake = "has to look like [\"clock\", [\"volume\", \"battery\"]]";
                return;
            }
            root.set(value);
        }
    }
}

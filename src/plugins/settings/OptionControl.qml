// SPDX-License-Identifier: GPL-3.0-or-later
// What an option is changed with. Each kind is an Option....qml.

import QtQuick

Item {
    required property var option
    required property real room         // the widest it can be
    readonly property var value: Files.value(option)
    property string mistake: ""         // what is wrong with what was typed

    function set(value) {
        mistake = Files.mistake(option, value);
        if (mistake !== "")
            return false;
        Files.set(option, value);
        return true;
    }
}

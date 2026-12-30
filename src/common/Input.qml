// SPDX-License-Identifier: GPL-3.0-or-later
// Text to type.

import QtQuick
import qs.config

TextInput {
    id: input

    property alias hint: hint.text      // shows while there is no text

    clip: true
    color: Config.theme.text
    selectionColor: Config.theme.accent
    selectedTextColor: Config.theme.background
    font.family: Config.hem.font
    font.pixelSize: Config.px(14)
    font.weight: Font.DemiBold

    // as in a terminal
    Keys.onPressed: event => {
        if (event.modifiers !== (Qt.ControlModifier | Qt.ShiftModifier))
            return;
        if (event.key === Qt.Key_V)
            paste();
        else if (event.key === Qt.Key_C)
            copy();
        else
            return;
        event.accepted = true;
    }

    Label {
        id: hint
        visible: input.text === ""
        anchors.fill: parent
        horizontalAlignment: input.horizontalAlignment
        verticalAlignment: input.verticalAlignment
        elide: Text.ElideRight
        opacity: 0.5
        font.pixelSize: input.font.pixelSize
    }
}

// SPDX-License-Identifier: GPL-3.0-or-later
// A button that Tab gets to.

import QtQuick
import qs.config
import qs.panels

PanelButton {
    activeFocusOnTab: true
    Keys.onReturnPressed: clicked(null)
    Keys.onSpacePressed: clicked(null)

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: "transparent"
        border.color: Config.theme.text
        border.width: parent.activeFocus ? 2 : 0
    }
}

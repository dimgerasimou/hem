// SPDX-License-Identifier: GPL-3.0-or-later
// Any text on screen.

import QtQuick
import qs.config

Text {
    color: Config.theme.text
    textFormat: Text.PlainText
    font.family: Config.hem.font
    font.pixelSize: Config.px(15)
    font.weight: Font.DemiBold
}

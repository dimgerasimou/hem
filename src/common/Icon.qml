// SPDX-License-Identifier: GPL-3.0-or-later
// An icon, by one of the names in Icons.qml or of any Material Symbol, or a
// character from a Nerd Font.

import QtQuick
import qs.config

Text {
    property string name

    readonly property bool glyph: /[^\x00-\x7f]/.test(name)

    text: Icons.symbol(name)
    color: Config.theme.text
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    font.family: glyph ? Config.hem.icon_font : Icons.family
}

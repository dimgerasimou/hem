// SPDX-License-Identifier: GPL-3.0-or-later
// One of the icons in Icons.qml.

import QtQuick
import qs.config

Text {
    property string name

    text: Icons.glyph(name)
    color: Config.theme.text
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    font.family: Config.hem.icon_font
}

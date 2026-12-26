// SPDX-License-Identifier: GPL-3.0-or-later
// What everything on screen lies on: rounded, see-through and with a line
// around it.

import QtQuick
import qs.config

Rectangle {
    radius: Math.min(width, height) / 2
    color: Qt.alpha(Config.theme.background, Config.theme.opacity)
    border.color: Config.theme.border
    border.width: Config.theme.border_width
}

// SPDX-License-Identifier: GPL-3.0-or-later
// The background of items that lie together.

import QtQuick
import Quickshell
import qs.common
import qs.config

Glass {
    id: pill

    required property var bar
    property real offsetX       // from the window to what it is in
    property real offsetY

    radius: Math.min(width, height) / 2 * bar.roundness
    color: bar.background
    border.width: bar.look.border ? Config.theme.border_width : 0

    readonly property Region region: Region {
        x: Math.round(pill.offsetX + pill.x)
        y: Math.round(pill.offsetY + pill.y)
        width: pill.visible ? Math.round(pill.width) : 0
        height: pill.visible ? Math.round(pill.height) : 0
        radius: pill.radius
    }
}

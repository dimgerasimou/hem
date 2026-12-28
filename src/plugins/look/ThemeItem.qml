// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import qs.bar
import qs.config

BarItem {
    id: item

    readonly property color background: Config.theme.background

    BarIcon {
        bar: item.bar
        name: item.background.hslLightness > 0.5 ? "light_mode" : "dark_mode"
    }
}

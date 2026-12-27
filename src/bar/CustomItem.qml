// SPDX-License-Identifier: GPL-3.0-or-later
// An item of the user's own: an icon and what its command says.

import QtQuick
import qs.config
import qs.services

BarItem {
    id: item

    readonly property string title: name.slice("custom.".length)
    options: Config.bar.custom[title] ?? {}

    readonly property var said: CustomItems.said[title] ?? {}
    readonly property string text: String(said.text ?? "")
    readonly property string icon: said.icon ?? options.icon ?? ""
    readonly property color tint: Config.theme[said.color] ?? said.color ?? Config.theme.text
    shown: options.command ? text !== "" || !!said.icon : icon !== ""

    BarIcon {
        bar: item.bar
        visible: item.icon !== ""
        name: item.icon
        color: item.tint
    }
    BarText {
        bar: item.bar
        visible: item.text !== "" && (item.icon === "" || item.shows(item.options.text))
        width: Math.min(implicitWidth, item.bar.vertical ? item.bar.itemSize : item.options.width ?? 0)
        text: item.text
        color: item.tint
        elide: Text.ElideRight
    }
}

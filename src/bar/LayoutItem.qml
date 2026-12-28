// SPDX-License-Identifier: GPL-3.0-or-later
import qs.common
import qs.services

BarItem {
    id: item

    readonly property string layout: Compositor.desks[bar.screen.name]?.layout ?? ""
    shown: layout !== ""

    BarIcon {
        bar: item.bar
        name: Icons.layout(item.layout)
    }
    BarText {
        bar: item.bar
        visible: item.shows(item.options.text)
        text: Compositor.layoutName(item.layout)
    }
}

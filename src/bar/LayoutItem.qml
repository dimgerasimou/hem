// SPDX-License-Identifier: GPL-3.0-or-later
import qs.services

BarItem {
    id: item

    readonly property string layout: Compositor.desks[bar.screen.name]?.layout ?? ""
    shown: layout !== ""

    BarIcon {
        bar: item.bar
        name: ({ master: "view_quilt", dwindle: "dashboard", scrolling: "view_carousel",
            monocle: "crop_square" })[item.layout] ?? "grid_view"
    }
}

// SPDX-License-Identifier: GPL-3.0-or-later
import qs.services

BarItem {
    id: item

    shown: options.show === "always" || Notifications.unseen > 0 || DoNotDisturb.on

    BarIcon {
        bar: item.bar
        name: DoNotDisturb.on ? "bell-sleep" : "bell"
        opacity: DoNotDisturb.on ? 0.5 : 1
    }
    BarBadge {
        bar: item.bar
        count: item.options.count ? Notifications.unseen : 0
    }
}

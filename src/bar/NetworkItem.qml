// SPDX-License-Identifier: GPL-3.0-or-later
import qs.services

BarItem {
    id: item

    BarIcon {
        bar: item.bar
        name: Network.wired ? "lan" : !Network.connected ? "wifi_off"
            : Network.strength < 0.34 ? "wifi_1_bar" : Network.strength < 0.67 ? "wifi_2_bar" : "wifi"
        opacity: Network.connected ? 1 : 0.5
    }
    BarText {
        bar: item.bar
        visible: item.shows(item.options.text) && Network.connected
        text: Network.name
    }
}

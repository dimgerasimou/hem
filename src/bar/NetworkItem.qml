// SPDX-License-Identifier: GPL-3.0-or-later
import qs.common
import qs.services

BarItem {
    id: item

    BarIcon {
        bar: item.bar
        name: Network.wired ? "lan" : !Network.connected ? "wifi_off"
            : Icons.wifi(Network.strength)
        opacity: Network.connected ? 1 : 0.5
    }
    BarText {
        bar: item.bar
        visible: item.shows(item.options.text) && Network.connected
        text: Network.name
    }
}

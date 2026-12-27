// SPDX-License-Identifier: GPL-3.0-or-later
import Quickshell.Bluetooth

BarItem {
    id: item

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    readonly property var connected: Bluetooth.devices.values.filter(d => d.connected)
    shown: adapter !== null && (options.show === "always"
        || adapter.enabled && (options.show === "on" || connected.length > 0))

    BarIcon {
        bar: item.bar
        name: !item.adapter?.enabled ? "bluetooth_disabled"
            : item.connected.length > 0 ? "bluetooth_connected" : "bluetooth"
        opacity: item.adapter?.enabled ? 1 : 0.5
    }
    BarText {
        bar: item.bar
        visible: item.shows(item.options.text) && item.connected.length > 0
        text: item.connected.map(d => d.name).join(", ")
    }
}

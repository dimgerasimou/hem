// SPDX-License-Identifier: GPL-3.0-or-later
// The Bluetooth devices this computer knows. A click connects or disconnects.

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs.common

PanelList {
    title: "Bluetooth"
    empty: Bluetooth.defaultAdapter?.enabled ? "No devices are paired" : "Bluetooth is off"
    count: known.count

    Repeater {
        id: known
        model: ScriptModel {
            values: Bluetooth.devices.values.filter(d => d.paired || d.connected)
                .sort((a, b) => b.connected - a.connected || a.name.localeCompare(b.name))
        }
        PanelList.Entry {
            required property BluetoothDevice modelData
            icon: Icons.bluetooth(modelData.icon)
            title: modelData.name
            chosen: modelData.connected
            note: modelData.state === BluetoothDeviceState.Connecting ? "Connecting..."
                : modelData.state === BluetoothDeviceState.Disconnecting ? "Disconnecting..."
                : modelData.connected && modelData.batteryAvailable ? `${Math.round(modelData.battery * 100)}%` : ""
            onClicked: modelData.connected = !modelData.connected
        }
    }
}

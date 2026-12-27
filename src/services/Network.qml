// SPDX-License-Identifier: GPL-3.0-or-later
// The connection in use, from NetworkManager.
pragma Singleton

import Quickshell
import Quickshell.Networking

Singleton {
    readonly property var _devices: Networking.devices.values.filter(d => d.connected)
    readonly property var _wired: _devices.find(d => d.type === DeviceType.Wired) ?? null
    readonly property var _wifi: _devices.find(d => d.type === DeviceType.Wifi)?.networks.values.find(n => n.connected) ?? null

    readonly property bool wired: _wired !== null
    readonly property bool connected: wired || _wifi !== null
    readonly property string name: _wired?.name ?? _wifi?.name ?? ""
    readonly property real strength: _wifi?.signalStrength ?? 0     // of the Wi-Fi, 0 to 1
}

// SPDX-License-Identifier: GPL-3.0-or-later
// The network, from NetworkManager.
pragma Singleton

import Quickshell
import Quickshell.Networking

Singleton {
    readonly property var _devices: Networking.devices.values
    readonly property var _wired: _devices.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property var _wifi: networks.find(n => n.connected) ?? null

    // the connection in use
    readonly property bool wired: _wired !== null
    readonly property bool connected: wired || _wifi !== null
    readonly property string name: _wired?.name ?? wifiName
    readonly property real strength: _wifi?.signalStrength ?? 0     // of the Wi-Fi, 0 to 1

    readonly property WifiDevice wifi: _devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property bool wifiOn: Networking.wifiEnabled
    readonly property string wifiName: _wifi?.name ?? ""
    readonly property var networks: wifi?.networks.values ?? []

    function setWifi(on) {
        Networking.wifiEnabled = on;
    }
}

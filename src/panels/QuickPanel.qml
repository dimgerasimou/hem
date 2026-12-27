// SPDX-License-Identifier: GPL-3.0-or-later
// The things to turn on and off, the brightness and the power profile. The
// networks and the Bluetooth devices open in its place.

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs.config
import qs.services

PanelContent {
    id: panel

    readonly property int across: Config.px(380)
    property string page: ""            // "wifi", "bluetooth" or the first one
    readonly property var options: Config.panels.quick

    function reset() {
        page = "";
        Compositor.readNightLight();
        if (options.brightness)
            brightness.reset();
    }

    Keys.onEscapePressed: event => {
        event.accepted = page !== "";
        page = "";
    }

    // ---- what each toggle is; one without "there" is left out

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    readonly property var toggles: ({
        wifi: {
            there: Network.wifi !== null,
            icon: Network.wifiOn ? "wifi" : "wifi_off",
            title: "Wi-Fi",
            text: !Network.wifiOn ? "Off" : Network.wifiName || "Not connected",
            on: Network.wifiOn,
            more: true,
            set: to => Network.setWifi(to)
        },
        bluetooth: {
            there: adapter !== null,
            icon: adapter?.enabled ? "bluetooth" : "bluetooth_disabled",
            title: "Bluetooth",
            text: !adapter?.enabled ? "Off"
                : Bluetooth.devices.values.filter(d => d.connected).map(d => d.name).join(", ") || "Not connected",
            on: adapter?.enabled ?? false,
            more: true,
            set: to => {
                if (to && adapter.state === BluetoothAdapterState.Blocked)
                    Quickshell.execDetached(["sh", "-c", "rfkill unblock bluetooth && bluetoothctl power on"]);
                else
                    adapter.enabled = to;
            }
        },
        dnd: {
            there: true,
            icon: DoNotDisturb.on ? "bell-sleep" : "bell",
            title: "Do not disturb",
            on: DoNotDisturb.on,
            set: to => DoNotDisturb.set(to)
        },
        caffeine: {
            there: true,
            icon: "coffee",
            title: "Caffeine",
            text: Caffeine.on ? "Stays awake" : "Off",
            on: Caffeine.on,
            set: to => Caffeine.set(to)
        },
        night_light: {
            there: Compositor.hasNightLight,
            icon: "nightlight",
            title: "Night light",
            on: Compositor.nightLight,
            set: to => Compositor.setNightLight(to)
        },
        microphone: {
            there: Audio.input.node !== null,
            icon: Audio.input.muted ? "microphone-off" : "microphone",
            title: "Microphone",
            text: Audio.input.muted ? "Muted" : "On",
            on: !Audio.input.muted,
            set: () => Audio.input.toggleMute()
        }
    })
    readonly property var shown: options.toggles.filter(name => toggles[name].there)

    Flow {
        id: grid
        width: panel.across
        visible: panel.page === "" && panel.shown.length > 0
        spacing: Config.px(8)

        Repeater {
            model: ScriptModel { values: panel.shown }
            QuickTile {
                required property string modelData
                required property int index
                readonly property var toggle: panel.toggles[modelData]
                // the last one of an odd number has the row for itself
                width: index === panel.shown.length - 1 && index % 2 === 0 ? panel.across
                    : (panel.across - grid.spacing) / 2
                icon: toggle.icon
                title: toggle.title
                text: toggle.text ?? (toggle.on ? "On" : "Off")
                on: toggle.on
                more: toggle.more ?? false
                onToggled: toggle.set(!toggle.on)
                onOpened: panel.page = modelData
            }
        }
    }

    BrightnessMenu {
        id: brightness
        visible: panel.page === "" && panel.options.brightness && known.length > 0
        width: panel.across
    }

    ProfileSwitch {
        visible: panel.page === "" && panel.options.profiles && Power.profiles.length > 1
        width: panel.across
    }

    PanelHeading {
        readonly property int minutes: Power.minutesLeft
        readonly property string time: minutes >= 60 ? `${Math.floor(minutes / 60)} h ${minutes % 60} min` : `${minutes} min`
        visible: panel.page === "" && Power.hasBattery
        x: Config.px(4)
        text: `Battery ${Power.percent}%` + (minutes <= 0 ? "" : Power.onBattery ? `, ${time} left` : `, full in ${time}`)
    }

    WifiList {
        visible: panel.page === "wifi"
        across: panel.across
        open: visible && panel.open
        onBack: panel.page = ""
    }
    BluetoothList {
        visible: panel.page === "bluetooth"
        across: panel.across
        onBack: panel.page = ""
    }
}

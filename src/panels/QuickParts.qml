// SPDX-License-Identifier: GPL-3.0-or-later
// What the parts of the quick settings are, by name: those of hem, of plugins and
// the user's own. Each { kind, there, icon, title, text, on, run, panel, page, other },
// where other is what only a right click does.

import QtQml
import Quickshell
import Quickshell.Bluetooth
import qs.config
import qs.plugins
import qs.services

QtObject {
    id: root

    readonly property var all: {
        const all = {};
        for (const name in _own)
            all[name] = Object.assign({ kind: "tile", there: true }, Config.quickParts[name], _own[name]);
        for (const name in Plugins.quick)
            all[name] = Object.assign({ kind: Plugins.quickKind(Plugins.quick[name]), there: true }, Plugins.quick[name]);
        for (const title of Config.customItems)
            all[`custom.${title}`] = _custom(title);
        return all;
    }

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    readonly property var _own: ({
        wifi: {
            there: Network.wifi !== null,
            icon: Network.wifiOn ? "wifi" : "wifi_off",
            text: !Network.wifiOn ? "Off" : Network.wifiName || "Not connected",
            on: Network.wifiOn,
            run: () => Network.setWifi(!Network.wifiOn),
            page: "wifi"
        },
        bluetooth: {
            there: adapter !== null,
            icon: adapter?.enabled ? "bluetooth" : "bluetooth_disabled",
            text: !adapter?.enabled ? "Off"
                : Bluetooth.devices.values.filter(d => d.connected).map(d => d.name).join(", ") || "Not connected",
            on: adapter?.enabled ?? false,
            run: () => {
                if (adapter.state === BluetoothAdapterState.Blocked)
                    Quickshell.execDetached(["sh", "-c", "rfkill unblock bluetooth && bluetoothctl power on"]);
                else
                    adapter.enabled = !adapter.enabled;
            },
            page: "bluetooth"
        },
        dnd: {
            icon: DoNotDisturb.on ? "bell-sleep" : "bell",
            on: DoNotDisturb.on,
            run: () => DoNotDisturb.set(!DoNotDisturb.on)
        },
        caffeine: {
            text: Caffeine.on ? "Stays awake" : "Off",
            on: Caffeine.on,
            run: () => Caffeine.set(!Caffeine.on)
        },
        night_light: {
            there: Compositor.hasNightLight,
            text: Compositor.nightLight ? `${Config.controls.night_light.temperature} K` : "Off",
            on: Compositor.nightLight,
            run: () => Compositor.setNightLight(!Compositor.nightLight),
            page: "night_light"
        },
        microphone: {
            there: Audio.input.node !== null,
            icon: Audio.input.muted ? "microphone-off" : "microphone",
            text: Audio.input.muted ? "Muted" : "On",
            on: !Audio.input.muted,
            run: () => Audio.input.toggleMute()
        },
        language: {
            there: Compositor.language !== "",
            text: Config.nameOf(Compositor.language),
            run: () => Compositor.nextLanguage()
        },
        volume: { there: Audio.output.node !== null },
        brightness: { there: Object.keys(Brightness.levels).length > 0 },
        profiles: { there: Power.profiles.length > 1 },
        media: { there: Media.player !== null },
        battery: { there: Power.hasBattery }
    })

    function _custom(title) {
        const options = Config.bar.custom[title] ?? {};
        const said = CustomItems.said[title] ?? {};
        const act = what => () => Commands.act(options[what], Monitors.active);
        return {
            kind: options.command ? "tile" : "button",
            there: options.command ? !!said.text || !!said.icon : !!options.icon,
            icon: said.icon ?? (options.icon || "terminal"),
            title: Config.nameOf(title, title.charAt(0).toUpperCase() + title.slice(1)),
            text: String(said.text ?? ""),
            on: said.on ?? false,
            run: options.click ? act("click") : undefined,
            other: options.right_click ? act("right_click") : undefined
        };
    }
}

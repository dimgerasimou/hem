// SPDX-License-Identifier: GPL-3.0-or-later
// The icons: Google's Material Symbols, which come with hem. Every name on
// fonts.google.com/icons works; these are hem's own names for some.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    readonly property string family: file.name

    readonly property var names: ({
        "volume-high": "volume_up",
        "volume-medium": "volume_down",
        "volume-low": "volume_mute",
        "volume-off": "volume_off",
        "microphone": "mic",
        "microphone-off": "mic_off",
        "brightness": "brightness_6",
        "language": "translate",
        "caps": "keyboard_capslock",
        "num": "dialpad",
        "scroll": "swap_vert",
        "touchpad": "trackpad_input",
        "charger": "bolt",
        "battery": "battery_android_5",
        "battery-low": "battery_alert",
        "leaf": "eco",
        "scales": "balance",
        "gamepad": "sports_esports",
        "speedometer": "speed",
        "bell": "notifications",
        "bell-sleep": "notifications_off",
        "eye": "visibility",
        "eye-off": "visibility_off",
        "up": "arrow_upward",
        "down": "arrow_downward",
        "done": "check",
        "suspend": "bedtime",
        "hibernate": "ac_unit",
        "reboot": "restart_alt",
        "shutdown": "power_settings_new"
    })

    // the font turns a name into its picture
    FontLoader {
        id: file
        source: Quickshell.shellPath("fonts/icons.ttf")
    }

    function symbol(name) {
        return names[name] ?? name;
    }

    function volume(percent, muted) {
        return muted || percent === 0 ? "volume-off"
            : percent < 34 ? "volume-low"
            : percent < 67 ? "volume-medium" : "volume-high";
    }

    function device(node) {
        const all = `${node.name} ${node.properties["device.icon-name"] ?? ""} ${node.properties["device.form-factor"] ?? ""}`.toLowerCase();
        return /head(phone|set)/.test(all) ? "headphones"
            : all.includes("bluez") ? "bluetooth"
            : all.includes("hdmi") ? "monitor" : "speaker";
    }
}

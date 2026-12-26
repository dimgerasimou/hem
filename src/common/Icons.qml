// SPDX-License-Identifier: GPL-3.0-or-later
// Icons by name, from the Material Design set in Nerd Fonts.
pragma Singleton

import Quickshell

Singleton {
    readonly property var glyphs: ({
        "volume-high": 0xf057e,
        "volume-medium": 0xf0580,
        "volume-low": 0xf057f,
        "volume-off": 0xf0581,
        "microphone": 0xf036c,
        "microphone-off": 0xf036d,
        "speaker": 0xf04c3,
        "headphones": 0xf02cb,
        "bluetooth": 0xf00af,
        "monitor": 0xf0379,
        "brightness": 0xf00e0,
        "keyboard": 0xf030c,
        "language": 0xf05ca,
        "caps": 0xf0632,
        "num": 0xf03a0,
        "scroll": 0xf0e79,
        "touchpad": 0xf07f8,
        "charger": 0xf06a5,
        "battery": 0xf0079,
        "battery-low": 0xf0083,
        "leaf": 0xf032a,
        "scales": 0xf05d1,
        "gamepad": 0xf0297,
        "speedometer": 0xf04c5,
        "bell": 0xf009a,
        "bell-sleep": 0xf00a0,
        "coffee": 0xf0176,
        "eye": 0xf0208,
        "eye-off": 0xf0209,
        "lock": 0xf033e,
        "logout": 0xf0343,
        "suspend": 0xf0904,
        "hibernate": 0xf0717,
        "reboot": 0xf0709,
        "shutdown": 0xf0425,
        "info": 0xf02fd
    })

    // An unknown name comes back as it is, so a glyph works too.
    function glyph(name) {
        return name in glyphs ? String.fromCodePoint(glyphs[name]) : name;
    }

    function volume(percent, muted) {
        return muted || percent === 0 ? "volume-off"
            : percent < 34 ? "volume-low"
            : percent < 67 ? "volume-medium" : "volume-high";
    }
}

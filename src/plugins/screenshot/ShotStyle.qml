// SPDX-License-Identifier: GPL-3.0-or-later
// How big things are for a thickness, which the wheel changes.
pragma Singleton

import Quickshell
import qs.config

Singleton {
    function line(thickness) {
        return Config.px(thickness);
    }
    function letters(thickness) {
        return Config.px(10 + thickness * 3);
    }
}

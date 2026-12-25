// SPDX-License-Identifier: GPL-3.0-or-later
// Whether the popup is silenced, until hem restarts.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    property bool on: false
    signal changed()

    function set(to) {
        if (to === on)
            return;
        on = to;
        changed();
    }
}

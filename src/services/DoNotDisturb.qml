// SPDX-License-Identifier: GPL-3.0-or-later
// Do not disturb: notifications only go to the list. Urgent ones still show.
pragma Singleton

import Quickshell

Singleton {
    property bool on: false
    signal changed()

    function set(to) {
        if (on === to)
            return;
        on = to;
        changed();
    }
}

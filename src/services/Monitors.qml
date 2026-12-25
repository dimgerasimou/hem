// SPDX-License-Identifier: GPL-3.0-or-later
// Which monitor is which.
pragma Singleton

import QtQuick
import Quickshell
import qs.config

Singleton {
    // the name of the monitor in use, such as "eDP-1"
    readonly property string active: Compositor.activeMonitor || (Quickshell.screens[0]?.name ?? "")

    // true if "wanted" is the screen's name or part of its model
    function matches(screen, wanted) {
        return screen.name === wanted
            || wanted !== "" && screen.model.toLowerCase().includes(wanted.toLowerCase());
    }

    function nameOf(monitor) {
        const screen = Quickshell.screens.find(s => s.name === monitor);
        return screen ? Config.nameOf(screen.name, screen.model || screen.name) : monitor;
    }
}

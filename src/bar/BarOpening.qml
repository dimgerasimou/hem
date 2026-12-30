// SPDX-License-Identifier: GPL-3.0-or-later
// Whether something of the bar is open, and by which item. Only one thing is at
// a time. A click anywhere else or another monitor closes it.

import QtQuick
import Quickshell
import qs.common
import qs.services

Scope {
    id: opening

    required property var bar
    property bool open: false
    property Item button                // it opens by this

    function toggle(at) {
        const same = open && button === at;
        if (!same)
            button = at;
        open = !same;
    }

    onOpenChanged: {
        if (open) {
            if (bar.keeper.opening)
                bar.keeper.opening.open = false;
            bar.keeper.opening = opening;
        } else if (bar.keeper.opening === opening) {
            bar.keeper.opening = null;
        }
    }
    Connections {
        target: Compositor
        function onActiveMonitorChanged() {
            if (Compositor.activeMonitor !== opening.bar.screen.name)
                opening.open = false;
        }
    }

    // a bar that is not wide lies above it meanwhile
    Elsewhere {
        screen: opening.bar.screen
        visible: opening.open
        exclusionMode: opening.bar.wide ? ExclusionMode.Auto : ExclusionMode.Ignore
        onClicked: opening.open = false
    }
}

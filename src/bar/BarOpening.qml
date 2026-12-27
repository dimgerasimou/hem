// SPDX-License-Identifier: GPL-3.0-or-later
// Whether something of the bar is open, and by which item. Only one thing is at
// a time. A click anywhere else or another monitor closes it.

import QtQuick
import Quickshell
import Quickshell.Wayland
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
            if (bar.opening)
                bar.opening.open = false;
            bar.opening = opening;
        } else if (bar.opening === opening) {
            bar.opening = null;
        }
    }
    Connections {
        target: Compositor
        function onActiveMonitorChanged() {
            if (Compositor.activeMonitor !== opening.bar.screen.name)
                opening.open = false;
        }
    }

    // Everywhere but what is open and the bar. A bar that is not wide lies above
    // it meanwhile. It never changes, so it costs nothing.
    PanelWindow {
        screen: opening.bar.screen
        visible: opening.open
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: opening.bar.wide ? ExclusionMode.Auto : ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.namespace: "hem-panel-elsewhere"
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: opening.open = false
        }
    }
}

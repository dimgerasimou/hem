// SPDX-License-Identifier: GPL-3.0-or-later
// The overview: every monitor shows its tags as small screens, with their
// windows in them. OverviewScreen draws one monitor.

import QtQuick
import Quickshell
import qs.services

Scope {
    id: root

    property bool open: false
    property string monitor     // the one that gets the keys

    // The window that the mouse drags, or null: { address, entry, from, x, y, width,
    // height, mouseX, mouseY }. It is measured across all monitors, as it can go to
    // another one.
    property var drag: null
    onDragChanged: landing.stop()
    signal dropped()

    function drop() {
        dropped();
        landing.restart();
    }

    // until then it stays where it was dropped, as the compositor moves it
    Timer {
        id: landing
        interval: 300
        onTriggered: root.drag = null
    }

    onOpenChanged: drag = null

    Component.onCompleted: {
        Compositor.animate("hem-overview", "fade");
        Compositor.animate("hem-overview-tags", "fade");
    }

    function toggle() {
        monitor = Monitors.active;
        Compositor.readWindows();
        open = !open;
    }

    // the window can be ""
    function go(on, tag, window) {
        open = false;
        leave.go = () => Compositor.showWindow(on, tag, window);
        leave.restart();
    }

    // no window gets the keys while the overview has them
    Timer {
        id: leave
        property var go
        interval: 50
        onTriggered: go()
    }

    Connections {
        target: Commands
        function onOverview() { root.toggle(); }
    }

    Variants {
        model: root.open ? Quickshell.screens : []
        OverviewScreen {
            required property var modelData
            screen: modelData
            overview: root
        }
    }
}

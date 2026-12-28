// SPDX-License-Identifier: GPL-3.0-or-later
// The bar, one on every monitor that has it.

import QtQuick
import Quickshell
import qs.config
import qs.popup
import qs.services

Scope {
    id: root

    required property Popup popup
    readonly property bool island: ["island", "notch"].includes(Config.bar.style)
    readonly property var screens: !Config.bar.enabled ? [] : Quickshell.screens.filter(s =>
        Config.bar.monitor === "all" || Monitors.matches(s, Config.bar.monitor))

    // true if panels can open from it on that monitor
    function isOn(monitor) {
        return Commands.bar.on && screens.some(s => s.name === monitor);
    }

    function showsPopup(screen) {
        return island && Config.bar[Config.bar.style].popup && Commands.bar.on && screens.includes(screen);
    }

    // true if notifications show on that monitor at all
    function showsNotice(screen) {
        const wanted = Config.notifications.monitor;
        return wanted === "all" || Monitors.matches(screen, wanted === "active" ? Notifications.monitor || Monitors.active : wanted);
    }

    // Those the island there shows. An urgent one doesn't keep it for long, but
    // then waits in the corner.
    function noticesOn(screen) {
        return island && Config.bar[Config.bar.style].notifications && Commands.bar.on && screens.includes(screen)
            && Commands.openPanel === "" && !Compositor.isFullscreen(screen.name) && showsNotice(screen)
            ? Notifications.showing.filter(e => e.fresh) : [];
    }

    // It comes and goes over its edge. The window of an island is much bigger
    // than the island, so that would be a long way.
    readonly property string entrance: island ? "fade" : Config.bar.position
    onEntranceChanged: Compositor.animate("hem-bar", entrance)
    Component.onCompleted: {
        Compositor.animate("hem-bar", entrance);
        Compositor.animate("hem-panel", "fade");
    }

    Variants {
        model: root.island ? [] : root.screens
        BarWindow {
            required property var modelData
            screen: modelData
            visible: Commands.bar.on
        }
    }
    Variants {
        model: root.island ? root.screens : []
        IslandWindow {
            required property var modelData
            screen: modelData
            popup: root.popup
            notices: root.noticesOn(modelData)
        }
    }
}

// SPDX-License-Identifier: GPL-3.0-or-later
// The bar, one on every monitor that has it.

import QtQuick
import Quickshell
import qs.config
import qs.services

Scope {
    // comes and goes over its edge
    readonly property string position: Config.bar.position
    onPositionChanged: Compositor.animate("hem-bar", position)
    Component.onCompleted: {
        Compositor.animate("hem-bar", position);
        Compositor.animate("hem-panel", "fade");
    }

    Variants {
        model: Config.bar.enabled ? Quickshell.screens.filter(s =>
            Config.bar.monitor === "all" || Monitors.matches(s, Config.bar.monitor)) : []
        BarWindow {
            required property var modelData
            screen: modelData
            visible: Commands.bar.on
        }
    }
}

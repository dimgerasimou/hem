// SPDX-License-Identifier: GPL-3.0-or-later
// A panel with something from src/panels in it, opened by `hem panel`.

import QtQuick
import qs.config
import qs.services

BarPanel {
    id: panel

    required property string name
    required property Component component
    required property string item       // of the bar, by which it opens
    readonly property int edge: Config.px(16)

    wanted: Qt.size((loader.item?.implicitWidth ?? 0) + 2 * edge, (loader.item?.implicitHeight ?? 0) + 2 * edge)

    onOpenChanged: {
        if (open)
            Commands.openPanel = name;
        else if (Commands.openPanel === name)
            Commands.openPanel = "";
    }

    Connections {
        target: Commands
        function onPanel(name, monitor) {
            if (name !== panel.name || monitor !== panel.bar.screen.name)
                return;
            loader.active = true;
            if (!panel.open) {
                loader.item.reset();
                loader.item.forceActiveFocus();
            }
            panel.toggle(panel.bar.items[panel.item] ?? null);
        }
    }

    Loader {
        id: loader
        x: panel.edge
        y: panel.edge
        active: false
        sourceComponent: panel.component
        Binding {
            target: loader.item
            property: "open"
            value: panel.open
        }
        Connections {
            target: loader.item
            function onDone() { panel.open = false; }
        }
    }
}

// SPDX-License-Identifier: GPL-3.0-or-later
// A panel in a window of its own, opened by `hem panel`.

import QtQuick
import qs.config
import qs.services

BarPanel {
    id: panel

    required property string modelData  // its name
    wanted: contents.wanted
    longest: Math.max(Config.px(700), contents.wanted.width + 2 * gap)

    onOpenChanged: {
        if (open)
            Commands.openPanel = modelData;
        else if (Commands.openPanel === modelData)
            Commands.openPanel = "";
    }

    Connections {
        target: Commands
        function onPanel(name, monitor) {
            if (name !== panel.modelData || monitor !== panel.bar.screen.name)
                return;
            if (panel.open) {
                panel.open = false;
                return;
            }
            contents.prepare();
            panel.toggle(panel.bar.itemFor(name));
        }
    }

    PanelContents {
        id: contents
        name: panel.modelData
        open: panel.open
        onDone: panel.open = false
    }
}

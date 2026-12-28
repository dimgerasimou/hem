// SPDX-License-Identifier: GPL-3.0-or-later
// The layouts to choose from, for the monitor it is on.

import QtQuick
import Quickshell
import qs.common
import qs.config
import qs.services

PanelContent {
    id: panel

    readonly property string monitor: QsWindow.window?.screen?.name ?? ""
    readonly property string used: Compositor.desks[monitor]?.layout ?? ""
    property int at: -1                 // where the keys are

    function reset() {
        at = -1;
    }
    function pick(name) {
        if (name !== used)
            Compositor.setLayout(monitor, name);
        done();
    }

    spacing: Config.px(4)

    Keys.onPressed: event => {
        const by = ({ [Qt.Key_Down]: 1, [Qt.Key_Tab]: 1, [Qt.Key_Up]: -1, [Qt.Key_Backtab]: -1 })[event.key];
        const all = Compositor.layouts;
        if (by)
            at = ((at < 0 ? all.indexOf(used) : at) + by + all.length) % all.length;
        else if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key) && at >= 0)
            pick(all[at]);
        else
            return;
        event.accepted = true;
    }

    Repeater {
        model: Compositor.layouts
        PanelButton {
            required property string modelData
            required property int index
            width: Config.px(200)
            icon: Icons.layout(modelData)
            text: Compositor.layoutName(modelData)
            chosen: modelData === panel.used
            onClicked: panel.pick(modelData)

            Rectangle {
                anchors.fill: parent
                visible: parent.index === panel.at
                radius: height / 2
                color: "transparent"
                border.color: Config.theme.text
                border.width: 2
            }
        }
    }
    PanelHeading {
        visible: Compositor.layouts.length === 0
        text: "hem knows no layouts here"
    }
}

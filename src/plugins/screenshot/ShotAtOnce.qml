// SPDX-License-Identifier: GPL-3.0-or-later
// Takes shot.atOnce, in a window too small to see that has a picture of every monitor.
// Everything in it is in pixels of the monitors. Each keeps its own, so with different
// scales they are not as big next to each other as they look, but all are sharp.

import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: window

    required property var shot
    readonly property var area: shot.atOnce ?? { x: 0, y: 0, width: 1, height: 1 }

    implicitWidth: 1
    implicitHeight: 1
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "hem-screenshot"
    mask: Region {}

    readonly property var screens: Quickshell.screens.filter(s => s.x < area.x + area.width && s.x + s.width > area.x
        && s.y < area.y + area.height && s.y + s.height > area.y)
    property int there: 0
    onThereChanged: if (there === screens.length) Qt.callLater(take)

    function take() {
        const all = Array.from({ length: pictures.count }, (_, i) => pictures.itemAt(i));
        let part;
        if (all.length === 1) {
            const only = all[0];
            only.x = -Math.round((area.x - only.modelData.x) * only.sharp);
            only.y = -Math.round((area.y - only.modelData.y) * only.sharp);
            part = { width: area.width * only.sharp, height: area.height * only.sharp };
        } else {
            place(all, "x", "width");
            place(all, "y", "height");
            part = { width: Math.max(...all.map(p => p.x + p.width)), height: Math.max(...all.map(p => p.y + p.height)) };
        }
        shot.take(cut, part, 1, devicePixelRatio, shot.options.copy, shot.options.save || !shot.options.copy);
    }

    // puts each one behind those that end before it, along one side
    function place(all, start, length) {
        const first = Math.min(...all.map(p => p.modelData[start]));
        for (const picture of all.slice().sort((a, b) => a.modelData[start] - b.modelData[start])) {
            const screen = picture.modelData;
            const gap = before => screen[start] - before.modelData[start] - before.modelData[length];
            const before = all.filter(p => gap(p) >= 0);
            picture[start] = before.length === 0 ? Math.round((screen[start] - first) * picture.sharp)
                : Math.max(...before.map(p => p[start] + p[length] + Math.round(gap(p) * p.sharp)));
        }
    }

    // a monitor may be gone, or not give its picture
    Timer {
        running: true
        interval: 3000
        onTriggered: window.shot.atOnce = null
    }

    Item {
        id: cut
        clip: true

        Repeater {
            id: pictures
            model: window.screens
            ScreencopyView {
                required property var modelData
                readonly property real sharp: Math.max(width, height) / Math.max(modelData.width, modelData.height)
                width: sourceSize.width
                height: sourceSize.height
                captureSource: modelData
                onHasContentChanged: if (hasContent) window.there++
            }
        }
    }
}

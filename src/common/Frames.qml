// SPDX-License-Identifier: GPL-3.0-or-later
// One clock for everything that springs, so what moves together stays together
// also when it didn't start together.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    property int moving: 0          // how many springs need it
    signal frame(time: real)        // seconds since the last one

    FrameAnimation {
        property double began       // when it started, in ms
        property real time          // how far it is since, in s

        running: root.moving > 0
        onRunningChanged: {
            began = Date.now();
            time = 0;
        }
        onTriggered: {
            // The first frames can come in a burst, each counted as a whole
            // one, so never run ahead of the clock.
            const ahead = time - (Date.now() - began) / 1000;
            const step = Math.max(0, Math.min(frameTime, 0.034, 0.02 - ahead));
            time += step;
            root.frame(step);
        }
    }
}

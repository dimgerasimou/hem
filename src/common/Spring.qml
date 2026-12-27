// SPDX-License-Identifier: GPL-3.0-or-later
// A number that follows its target like something on a spring. It keeps its
// speed when the target changes on the way.

import QtQuick

QtObject {
    id: root

    property real target
    property real value
    property real stiffness: 700
    property real damping: 1        // below 1 it swings past the target
    property bool still: false      // go there at once

    property bool running: false
    property real _speed: 0

    onTargetChanged: {
        if (still)
            settle();
        else
            running = true;
    }

    onRunningChanged: Frames.moving += running ? 1 : -1
    Component.onDestruction: if (running) Frames.moving--

    readonly property Connections _frames: Connections {
        target: Frames
        enabled: root.running
        function onFrame(time) { root._move(time); }
    }

    function _move(time) {
        // small steps, so it is the same at every refresh rate
        const steps = Math.ceil(time / 0.002);
        for (let i = 0; i < steps; i++) {
            _speed += (stiffness * (target - value) - 2 * damping * Math.sqrt(stiffness) * _speed) * time / steps;
            value += _speed * time / steps;
        }
        if (Math.abs(target - value) < 0.002 && Math.abs(_speed) < 0.02)
            settle();
    }

    function settle() {
        running = false;
        _speed = 0;
        value = target;
    }
}

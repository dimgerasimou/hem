// SPDX-License-Identifier: GPL-3.0-or-later
// A number that follows its target like something on a spring. It keeps its
// speed when the target changes on the way.

import QtQuick

FrameAnimation {
    property real target
    property real value
    property real stiffness: 700
    property real damping: 1        // below 1 it swings past the target
    property bool still: false      // go there at once

    property real _speed: 0
    property double _began: 0       // when it started, in ms
    property real _time: 0          // how far it is since, in s

    onRunningChanged: {
        _began = Date.now();
        _time = 0;
    }

    onTargetChanged: {
        if (still)
            settle();
        else
            start();
    }

    onTriggered: {
        // The first frames can come in a burst, each counted as a whole one, so
        // never run ahead of the clock.
        const ahead = _time - (Date.now() - _began) / 1000;
        const time = Math.max(0, Math.min(frameTime, 0.034, 0.02 - ahead));
        _time += time;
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
        stop();
        _speed = 0;
        value = target;
    }
}

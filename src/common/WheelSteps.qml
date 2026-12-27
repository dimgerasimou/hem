// SPDX-License-Identifier: GPL-3.0-or-later
// Counts the steps of a mouse wheel; touchpads send parts of one.

import QtQuick

QtObject {
    property int _turned: 0

    // whole steps, up is positive
    function of(event) {
        _turned += event.angleDelta.y || event.angleDelta.x;
        const steps = Math.trunc(_turned / 120);
        _turned -= steps * 120;
        return steps;
    }
}

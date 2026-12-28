// SPDX-License-Identifier: GPL-3.0-or-later
// It stays open, to try several looks.

import QtQuick
import qs.panels

PanelContent {
    id: panel
    Keys.forwardTo: [choices]

    function reset() {
        choices.reset();
    }
    LookChoices { id: choices }
}

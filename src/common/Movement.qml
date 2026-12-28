// SPDX-License-Identifier: GPL-3.0-or-later
// How a Highlight in a panel moves: the way the bar does. It starts in its place.

import QtQuick
import qs.config

QtObject {
    property bool shown: true
    property bool forward

    property bool _ready: false
    Component.onCompleted: Qt.callLater(() => _ready = true)

    readonly property bool still: !_ready || !shown || Config.bar.animation === "none"
    readonly property bool fluid: Config.bar.animation === "fluid"
    readonly property bool fades: Config.bar.animation === "fade"
}

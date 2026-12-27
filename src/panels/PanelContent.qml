// SPDX-License-Identifier: GPL-3.0-or-later
// What is in a panel, from top to bottom.

import QtQuick
import qs.config

Column {
    property bool open: false
    signal done()                       // closes the panel

    function reset() {}                 // before it opens

    width: implicitWidth
    spacing: Config.px(12)
}

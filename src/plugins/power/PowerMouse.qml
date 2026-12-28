// SPDX-License-Identifier: GPL-3.0-or-later
// The mouse on one button.

import QtQuick

MouseArea {
    required property var menu
    required property string name

    anchors.fill: parent
    hoverEnabled: true
    // moving chooses, so a pointer that was already there doesn't
    onPositionChanged: menu.select(name)
    onClicked: menu.choose(name)
}

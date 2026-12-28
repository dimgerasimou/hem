// SPDX-License-Identifier: GPL-3.0-or-later
// A tag as a small screen, without its windows.

import QtQuick
import qs.common
import qs.config

Rectangle {
    id: tag

    required property var entry
    required property var place
    readonly property bool selected: entry?.selected ?? false

    radius: Config.px(16)
    color: Qt.alpha(Config.theme.surface, 0.35)
    border.color: selected ? Qt.alpha(Config.theme.accent, 0.6) : Qt.alpha(Config.theme.text, 0.1)
    border.width: Config.px(1)

    Label {
        anchors.centerIn: parent
        visible: !(tag.entry?.occupied ?? false)
        text: tag.entry?.number ?? ""
        color: tag.selected ? Config.theme.accent : Qt.alpha(Config.theme.text, 0.25)
        font.pixelSize: tag.height * 0.25
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        // not when it opens under a mouse that rests
        onPositionChanged: tag.place.choose(tag.entry.number, "")
        onClicked: tag.place.overview.go(tag.place.monitor, tag.entry.number, "")
    }
}

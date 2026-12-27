// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import qs.config
import qs.services

BarItem {
    id: item

    readonly property string title: Compositor.activeMonitor === bar.screen.name ? Compositor.windowTitle : ""
    property string last
    shown: last !== "" && !bar.vertical

    // between two windows there is none for a moment
    onTitleChanged: {
        if (title !== "")
            last = title;
        none.restart();
    }
    Timer {
        id: none
        interval: 80
        onTriggered: item.last = item.title
    }
    Component.onCompleted: last = title

    BarText {
        bar: item.bar
        text: item.last
        width: Math.min(implicitWidth, Config.px(item.options.width))
        elide: Text.ElideRight
        opacity: 0.65
        font.weight: Font.Medium
    }
}

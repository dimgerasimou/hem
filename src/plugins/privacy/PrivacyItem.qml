// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import qs.bar
import qs.config
import qs.services

BarItem {
    id: item

    // They stay as they were while it goes away.
    property bool listened: false
    property bool watched: false
    property var names: []
    readonly property var now: [Privacy.listeners.length > 0, Privacy.screenShared, Privacy.names]
    onNowChanged: {
        const [microphone, screen] = now;
        shown = microphone || screen;
        if (shown)
            [listened, watched, names] = now;
    }
    shown: false

    BarIcon {
        bar: item.bar
        visible: item.listened
        name: Audio.input.muted ? "microphone-off" : "microphone"
        color: Config.theme.warning
        opacity: Audio.input.muted ? 0.5 : 1
    }
    BarIcon {
        bar: item.bar
        visible: item.watched
        name: "screen_share"
        color: Config.theme.warning
    }
    BarText {
        bar: item.bar
        visible: item.shows(item.options.text) && item.names.length > 0
        text: item.names.join(", ")
    }
}

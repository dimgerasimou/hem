// SPDX-License-Identifier: GPL-3.0-or-later
// What plays: its picture, its title, and bars that lie flat while it is paused.
// After a while it can get small, or go away.

import QtQuick
import qs.common
import qs.services

BarItem {
    id: item

    readonly property var player: Media.player
    readonly property bool playing: player?.isPlaying ?? false
    property bool rests: true           // it has not played for a while
    readonly property bool small: rests && options.paused === "small"
    shown: player !== null && !(rests && options.paused === "hide")

    onPlayingChanged: {
        if (playing)
            rests = false;
        else
            pause.restart();
    }
    Timer {
        id: pause
        interval: item.options.paused_after * 1000
        onTriggered: item.rests = !item.playing
    }

    // it stays readable while the item goes away
    property string title
    readonly property string now: player?.trackTitle ?? ""
    onNowChanged: if (now !== "") title = now
    Component.onCompleted: {
        title = now;
        rests = !playing;
    }

    MediaPicture {
        visible: item.options.picture || item.small
        size: item.bar.unit(26)
        radius: size / 2 * item.bar.roundness
        source: item.player?.trackArtUrl ?? ""
    }
    BarText {
        bar: item.bar
        visible: !item.small && item.shows(item.options.text)
        width: Math.min(implicitWidth, item.options.width)
        text: item.title
        elide: Text.ElideRight
    }
    MediaBars {
        visible: !item.small && item.options.bars
        size: item.bar.unit(14)
        playing: item.playing
        moving: item.options.moving_bars
    }
}

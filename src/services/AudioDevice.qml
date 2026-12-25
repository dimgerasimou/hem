// SPDX-License-Identifier: GPL-3.0-or-later
// The output or the input in use.

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.config

QtObject {
    id: root

    required property PwNode node
    property int max: 100

    readonly property PwNodeAudio audio: node?.audio ?? null
    readonly property int percent: Math.round((audio?.volume ?? 0) * 100)
    readonly property bool muted: audio?.muted ?? false
    readonly property string name: node
        ? Config.nameOf(node.name, node.nickname, node.description || node.name) : ""

    signal levelChanged()
    signal muteChanged()
    signal deviceChanged()
    signal asked()          // a command set it, maybe to what it already was

    property string _last: ""

    // A new device reports its volume a moment after it is chosen; that is
    // not a change of volume.
    onNodeChanged: {
        settle.restart();
        if (!node || node.name === _last)
            return;
        const first = _last === "";
        _last = node.name;
        if (!first)
            Qt.callLater(() => deviceChanged());     // once "name" has followed
    }
    onPercentChanged: if (!settle.running && audio) levelChanged()
    onMutedChanged: if (!settle.running && audio) muteChanged()

    readonly property Timer settle: Timer { interval: 400; running: true }
    readonly property PwObjectTracker tracker: PwObjectTracker { objects: [root.node] }

    function step(by) {
        if (!audio)
            return;
        // something else may have set it above the maximum: don't jump down
        set(by > 0 ? Math.max(percent, Math.min(max, percent + by)) : percent + by);
    }

    function set(to) {
        if (!audio)
            return;
        audio.volume = Math.max(0, to) / 100;
        audio.muted = false;
        asked();
    }

    function toggleMute() {
        if (!audio)
            return;
        audio.muted = !audio.muted;
        asked();
    }
}

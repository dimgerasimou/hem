// SPDX-License-Identifier: GPL-3.0-or-later
// What plays music or video, from every program that tells (MPRIS).
pragma Singleton

import QtQml
import QtQml.Models
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    id: root

    // playerctld only repeats another one
    readonly property var players: Mpris.players.values.filter(p =>
        p.trackTitle !== "" && !p.dbusName.endsWith(".playerctld"))

    // the one that started last, or that the user chose
    readonly property MprisPlayer player: players.includes(_last) ? _last
        : players.find(p => p.isPlaying) ?? players[0] ?? null
    property MprisPlayer _last: null

    function choose(player) {
        _last = player;
    }

    Instantiator {
        model: ScriptModel { values: root.players }
        QtObject {
            required property MprisPlayer modelData
            readonly property bool playing: modelData.isPlaying
            onPlayingChanged: {
                if (playing)
                    root._last = modelData;
                else if (root.player === modelData && Commands.openPanel !== "media")
                    root._last = root.players.find(p => p.isPlaying) ?? modelData;
            }
        }
    }
}

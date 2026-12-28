// SPDX-License-Identifier: GPL-3.0-or-later
// Plays the sound of the timers over and over, on one output.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.config
import qs.plugins
import qs.services

QtObject {
    id: ringer

    required property PwNode node
    required property bool on
    readonly property var options: Plugins.options.timers
    // null until its volume is known
    readonly property PwNodeAudio audio: node?.ready ? node.audio : null

    // It stays on the output it began with.
    property PwNode _playing: null
    property var _before: null          // of an output that was muted
    property var _muted: []             // the programs that would be heard as well

    onAudioChanged: if (on && !_playing) _start()
    onOnChanged: on ? _start() : _stop()
    Component.onDestruction: _stop()

    function _start() {
        if (!audio)
            return;
        const silent = audio.muted || audio.volume < 0.005;
        if (silent && options.muted === "silent")
            return;
        _playing = node;
        if (silent) {
            _before = { volume: audio.volume, muted: audio.muted };
            _muted = Audio.programs.filter(p => p.ready && !p.audio.muted);
            _muted.forEach(p => p.audio.muted = true);
            Audio.output.settle.restart();
            audio.volume = Math.max(audio.volume, options.volume / 100);
            audio.muted = false;
        }
        _play();
    }

    function _play() {
        const part = Math.min(1, options.volume / 100 / Math.max(0.01, _playing.audio.volume));
        player.command = ["pw-play", "--target", _playing.name, "--volume", String(Math.pow(part, 3)),
            "-P", `{ node.name = ${Notifications.soundName}, media.role = Alarm, state.restore-props = false, node.dont-move = true }`,
            options.sound === "default" ? `${Plugins.folders.timers}/timer.ogg` : options.sound.replace(/^~/, Quickshell.env("HOME"))];
        player.running = true;
    }

    function _stop() {
        again.stop();
        player.running = false;
        if (_before && _playing?.audio) {
            Audio.output.settle.restart();
            _playing.audio.muted = _before.muted;
            _playing.audio.volume = _before.volume;
        }
        _muted.forEach(p => {
            if (p?.audio)
                p.audio.muted = false;
        });
        _before = null;
        _muted = [];
        _playing = null;
    }

    readonly property PwObjectTracker _tracker: PwObjectTracker {
        objects: [ringer.node, ringer._playing, ...(Timers.entries.length > 0 ? Audio.programs : [])]
    }
    readonly property Process _player: Process {
        id: player
        onExited: if (ringer.on) again.restart()
    }
    readonly property Timer _again: Timer {
        id: again
        interval: 500                   // also when the sound can't be played
        onTriggered: {
            if (ringer._playing?.audio) {
                ringer._play();
            } else {                    // that output is gone
                ringer._stop();
                ringer._start();
            }
        }
    }
}

// SPDX-License-Identifier: GPL-3.0-or-later
// Volume, microphone and the devices they belong to, from PipeWire.
pragma Singleton

import Quickshell
import Quickshell.Services.Pipewire
import qs.config

Singleton {
    readonly property AudioDevice output: AudioDevice {
        node: Pipewire.defaultAudioSink
        max: Config.controls.volume.max
    }
    readonly property AudioDevice input: AudioDevice {
        node: Pipewire.defaultAudioSource
    }

    // everything there is, hidden or not, in the user's order
    readonly property var outputs: SoundList.sorted(_devices.filter(n => n.isSink))
    readonly property var inputs: SoundList.sorted(_devices.filter(n => !n.isSink))
    readonly property var programs: SoundList.sorted(_nodes.filter(n =>
        n.type === PwNodeType.AudioOutStream && n.name !== Notifications.soundName))

    readonly property var _nodes: Pipewire.nodes.values.filter(n => n.audio)
    readonly property var _devices: _nodes.filter(n => !n.isStream)

    function use(node) {
        if (node.isSink)
            Pipewire.preferredDefaultAudioSink = node;
        else
            Pipewire.preferredDefaultAudioSource = node;
    }

    // and what it plays, if it plays several things
    function programName(node) {
        const name = SoundList.name(node);
        const several = programs.filter(p => SoundList.name(p) === name).length > 1;
        const title = node.properties["media.name"] ?? "";
        return name + (several && title !== "" ? ` · ${title}` : "");
    }
}

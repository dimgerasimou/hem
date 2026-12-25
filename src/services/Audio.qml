// SPDX-License-Identifier: GPL-3.0-or-later
// Volume, microphone and the devices they belong to, from PipeWire.
pragma Singleton

import QtQuick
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
}

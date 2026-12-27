// SPDX-License-Identifier: GPL-3.0-or-later
import qs.common
import qs.services

BarItem {
    id: item

    readonly property AudioDevice output: Audio.output
    readonly property AudioDevice input: Audio.input

    BarIcon {
        bar: item.bar
        visible: !!item.input.audio && (item.options.microphone === "always"
            || item.options.microphone === "muted" && item.input.muted)
        name: item.input.muted ? "microphone-off" : "microphone"
        opacity: item.input.muted ? 0.5 : 1
    }
    BarIcon {
        bar: item.bar
        name: Icons.volume(item.output.percent, item.output.muted)
        opacity: item.output.muted ? 0.5 : 1
    }
    BarText {
        bar: item.bar
        visible: item.shows(item.options.text) && !item.output.muted
        text: item.output.percent
    }
}

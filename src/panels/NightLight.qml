// SPDX-License-Identifier: GPL-3.0-or-later
// How warm the night light is, which stays in controls.toml.

import QtQuick
import qs.common
import qs.config
import qs.services

Column {
    id: root

    signal back()

    readonly property int least: 1000
    readonly property int most: 6000
    property int wanted: Config.controls.night_light.temperature

    spacing: Config.px(8)

    PanelButton {
        icon: "chevron_left"
        text: "Night light"
        onClicked: root.back()
    }
    PanelSlider {
        id: slider
        width: parent.width
        height: Config.px(42)
        icon: "nightlight"
        text: "Warmth"
        // in steps of 100 K, warmer to the right
        max: (root.most - root.least) / 100
        value: (root.most - Config.controls.night_light.temperature) / 100
        says: `${root.most - shown * 100} K`
        step: 1
        onMoved: level => {
            root.wanted = root.most - level * 100;
            if (!often.running)
                often.start();
        }
        onIconClicked: Compositor.setNightLight(!Compositor.nightLight)
    }
    PanelHeading {
        x: Config.px(12)
        width: parent.width - 2 * x
        wrapMode: Text.Wrap
        text: Compositor.nightLight ? "It is on." : "It is off, so a change shows for a moment."
    }

    // the file isn't written for every pixel
    Timer {
        id: often
        interval: 120
        onTriggered: Config.change("controls", ["night_light", "temperature"], root.wanted)
    }
}

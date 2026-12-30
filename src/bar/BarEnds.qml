// SPDX-License-Identifier: GPL-3.0-or-later
// The pills at the ends of the screen, away from an island or a notch. They have
// a window of their own, so that of the island stays small.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config

BarBase {
    id: window

    required property var island
    readonly property alias panels: panels
    keeper: island
    opening: island.opening

    screen: island.screen
    visible: island.visible
    // a notch touches the edge, but a pill needs some air
    distance: style === "notch" ? Math.round(Config.px(look.height) * 0.1) : look.distance
    thickness: Config.px(look.height) - (style === "notch" ? distance : 0)
    busy: opening !== null || island.touched

    BarPanels {
        id: panels
        bar: window
    }

    anchors {
        top: position !== "bottom"
        bottom: position !== "top"
        left: position !== "right"
        right: position !== "left"
    }
    implicitWidth: room
    implicitHeight: room
    exclusionMode: ExclusionMode.Ignore     // the island keeps the windows away
    wide: false
    WlrLayershell.layer: opening ? WlrLayer.Overlay : WlrLayer.Top
    BackgroundEffect.blurRegion: Config.hem.blur ? pills : null

    Region {
        id: pills
        regions: [...first.regions, ...last.regions]
    }

    // up to the edge of the screen, where it is easiest to hit
    component Reach: Region {
        required property var side
        readonly property int reach: window.out ? window.room : window.line
        readonly property int from: window.edgeFirst ? 0 : window.depth - reach
        x: window.vertical ? from : Math.floor(side.along)
        y: window.vertical ? Math.floor(side.along) : from
        width: window.vertical ? reach : Math.ceil(side.length)
        height: window.vertical ? Math.ceil(side.length) : reach
    }
    mask: Region {
        regions: [
            Reach { side: first },
            Reach { side: last }
        ]
    }

    BarSide {
        id: first
        bar: window
        entries: window.look.far_left
        pills: true
        along: window.look.margin
    }
    BarSide {
        id: last
        bar: window
        entries: window.look.far_right
        pills: true
        along: window.length - window.look.margin - length
    }
}

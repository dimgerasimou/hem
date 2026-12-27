// SPDX-License-Identifier: GPL-3.0-or-later
// For blur: a square without the part of a circle in it, which rounds off the
// screen where the bar begins.

import Quickshell

Region {
    id: corner

    required property var bar
    required property int size
    required property real along
    required property real across
    required property bool after        // the circle's centre is further along, not back

    readonly property int _along: after ? 0 : -size
    readonly property int _across: bar.edgeFirst ? 0 : -size

    x: Math.round(bar.vertical ? across : along)
    y: Math.round(bar.vertical ? along : across)
    width: size
    height: size
    Region {
        // the circle's own square is twice as big
        intersection: Intersection.Subtract
        shape: RegionShape.Ellipse
        x: corner.x + (corner.bar.vertical ? corner._across : corner._along)
        y: corner.y + (corner.bar.vertical ? corner._along : corner._across)
        width: 2 * corner.size
        height: 2 * corner.size
    }
}

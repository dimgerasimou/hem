// SPDX-License-Identifier: GPL-3.0-or-later
// What marks the chosen button. When it is fluid, its front runs ahead and its
// back follows, so it stretches and gets thinner on the way. When it fades,
// one disappears at the last button while one appears at the next.

import QtQuick
import qs.common
import qs.config

Item {
    id: highlight

    required property var menu
    property bool vertical: false
    required property real from         // where the chosen button starts
    required property real length
    required property real thickness
    property real corner: thickness / 2

    property real _last
    onFromChanged: {
        if (menu.fades && !menu.still) {
            old.begin = _last;
            old.opacity = now.opacity;
            now.opacity = 0;
            fade.restart();
        }
        _last = from;
    }

    ParallelAnimation {
        id: fade
        NumberAnimation { target: old; property: "opacity"; to: 0; duration: 180; easing.type: Easing.OutCubic }
        NumberAnimation { target: now; property: "opacity"; to: 1; duration: 180; easing.type: Easing.OutCubic }
    }

    component Blob: Rectangle {
        property real begin
        property real end: begin + highlight.length
        readonly property real stretch: (end - begin - highlight.length) / highlight.thickness
        readonly property real thin: highlight.thickness * (1 - Math.max(-0.05, Math.min(0.3, stretch * 0.3)))

        x: highlight.vertical ? (highlight.thickness - thin) / 2 : begin
        y: highlight.vertical ? begin : (highlight.thickness - thin) / 2
        width: highlight.vertical ? thin : end - begin
        height: highlight.vertical ? end - begin : thin
        radius: Math.min(width / 2, height / 2, highlight.corner * (1 + Math.max(0, stretch)))
        color: Config.theme.accent

        // how much of something it covers, 0 to 1
        function covers(centre, reach) {
            return opacity * Math.max(0, Math.min(1,
                (Math.min(end, centre + reach) - Math.max(begin, centre - reach)) / (2 * reach)));
        }
    }
    Blob {
        id: old
        opacity: 0
    }
    Blob {
        id: now
        begin: beginEdge.value
        end: endEdge.value
    }

    // from one colour to the other as it passes under something
    function tint(centre: real, reach: real, off: color, on: color): color {
        const covered = Math.max(now.covers(centre, reach), old.covers(centre, reach));
        const mix = (a, b) => a + (b - a) * covered;
        return Qt.rgba(mix(off.r, on.r), mix(off.g, on.g), mix(off.b, on.b), mix(off.a, on.a));
    }

    component Edge: Spring {
        property bool ahead
        still: highlight.menu.still || highlight.menu.fades
        stiffness: !highlight.menu.fluid ? 700 : ahead ? 800 : 210
        damping: !highlight.menu.fluid ? 1 : ahead ? 0.8 : 0.75
    }
    Edge {
        id: beginEdge
        target: highlight.from
        ahead: !highlight.menu.forward
    }
    Edge {
        id: endEdge
        target: highlight.from + highlight.length
        ahead: highlight.menu.forward
    }
}

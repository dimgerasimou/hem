// SPDX-License-Identifier: GPL-3.0-or-later
// What marks the chosen one of several things. When it is fluid, its front runs
// ahead and its back follows, so it stretches and gets thinner on the way. When
// it fades, one disappears at the last place while one appears at the next.

import QtQuick
import qs.config

Item {
    id: highlight

    required property var motion        // still, fluid, fades, and forward: which way it goes
    property bool vertical: false
    required property real from         // where the chosen one starts
    required property real length
    required property real thickness
    property real corner: thickness / 2

    // where it is on its way
    readonly property real middle: (now.begin + now.end) / 2
    readonly property real strength: now.opacity

    property real _last
    onFromChanged: {
        if (motion.fades && !motion.still) {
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

        function covers(centre, reach) {
            if (reach <= 0)
                return 0;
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

    // how much of something it covers, 0 to 1
    function covers(centre: real, reach: real): real {
        return Math.max(now.covers(centre, reach), old.covers(centre, reach));
    }

    // from one colour to the other as it passes under something
    function tint(centre: real, reach: real, off: color, on: color): color {
        const covered = covers(centre, reach);
        const mix = (a, b) => a + (b - a) * covered;
        return Qt.rgba(mix(off.r, on.r), mix(off.g, on.g), mix(off.b, on.b), mix(off.a, on.a));
    }

    component Edge: Spring {
        property bool ahead
        still: highlight.motion.still || highlight.motion.fades
        stiffness: !highlight.motion.fluid ? 700 : ahead ? 800 : 210
        damping: !highlight.motion.fluid ? 1 : ahead ? 0.8 : 0.75
    }
    Edge {
        id: beginEdge
        target: highlight.from
        ahead: !highlight.motion.forward
    }
    Edge {
        id: endEdge
        target: highlight.from + highlight.length
        ahead: highlight.motion.forward
    }
}

// SPDX-License-Identifier: GPL-3.0-or-later
// What position and orientation mean, wherever a settings file has them.
pragma Singleton

import Quickshell

Singleton {
    // true if it touches that edge; a corner touches two
    function at(options, edge) {
        return options.position.split("-").includes(edge);
    }

    // How it comes and goes: "fade", "grow", or the edge it slides from. In a
    // corner that is the one it lies or stands along; the center has none.
    function entrance(options) {
        if (options.appear !== "slide")
            return options.appear;
        const edges = isVertical(options) ? ["left", "right", "top", "bottom"] : ["top", "bottom", "left", "right"];
        return edges.find(e => at(options, e)) ?? "grow";
    }

    function isVertical(options) {
        return options.orientation === "vertical"
            || options.orientation === "auto" && ["left", "right"].includes(options.position);
    }
}

// SPDX-License-Identifier: GPL-3.0-or-later
// The windows that are open, on every tag and in the scratchpads, to go to one.
pragma Singleton

import QtQuick
import Quickshell
import qs.plugins
import qs.services
import "search.js" as Search

Singleton {
    readonly property string icon: "select_window"
    readonly property string hint: "Search the windows"
    readonly property string layout: "list"
    readonly property string empty: entries.length === 0 ? "No window is open" : ""
    readonly property bool several: Quickshell.screens.length > 1

    // the one in use last, so that Enter goes back to the one before it
    readonly property var entries: [].concat(...Quickshell.screens.map(screen => {
        const pads = Compositor.scratchpadsOn(screen.name);
        return Compositor.windowsOn(screen.name).map(w => {
            const app = DesktopEntries.heuristicLookup(w.app);
            const place = w.tag < 0 ? pads.find(p => p.number === w.tag)?.name ?? "" : String(w.tag);
            return {
                key: "",
                title: w.title || app?.name || w.app,
                note: several ? `${place} on ${Monitors.nameOf(screen.name)}` : place,
                also: `${app?.name ?? ""} ${w.app}`,
                app: app?.icon || w.app,
                icon: "select_window",
                weight: 10,
                recent: w.recent || Infinity,
                run: () => Compositor.showWindow(screen.name, w.tag, w.address)
            };
        });
    })).sort((a, b) => a.recent - b.recent)

    function prepare() {
        Compositor.readWindows();
    }

    function find(typed) {
        return typed.trim() === "" ? entries : Search.best(entries, typed, {}, 100);
    }
}

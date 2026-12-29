// SPDX-License-Identifier: GPL-3.0-or-later
// Which section of the launcher shows, and what every section shares. A section
// has an icon, a hint, a layout ("list", "tall" or "grid"), find(typed) for its
// entries, and may have prepare(), close(), and clear() along with clearable.
//
// An entry has a key, a title, run(), and maybe a note, an icon, the icon of an
// app, a clip or a glyph, marks for the letters that were found, a question to ask
// before it runs, remove(), and pin() along with pinned.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.plugins
import qs.services
import "search.js" as Search

Singleton {
    id: root

    property string section: "apps"
    readonly property var sections: Array.from(Plugins.options.launcher.sections)
    readonly property var all: ({ apps: Apps, windows: Windows, clipboard: Clipboard, symbols: Symbols, calculator: Calculator, menu: Menu })
    readonly property var source: all[section]

    function show(name) {
        if (name !== section)
            source.close?.();
        section = name;
        source.prepare?.();
    }

    function next(by) {
        const at = sections.indexOf(section);
        if (at >= 0 && sections.length > 1)
            show(sections[(at + by + sections.length) % sections.length]);
    }

    function copy(text) {
        Compositor.run(`printf %s ${Search.quote(text)} | wl-copy`);
        Commands.popup({ icon: "content_copy", value: -1, text: "Copied" });
    }

    // the picture of an app, which can be a file
    function picture(app) {
        return !app ? "" : /^(\/|file:)/.test(app) ? app : Quickshell.iconPath(app, true);
    }

    // ---- what is chosen most and lately comes first

    property var _used: ({})        // { uses, at } by key; uses halve in two weeks

    function weight(key) {
        const used = Plugins.options.launcher.learn ? _used[key] : null;
        return used ? used.uses * Math.pow(0.5, (Date.now() - used.at) / (14 * 86400000)) : 0;
    }

    // points for the search, by key
    function bonuses() {
        const points = {};
        for (const key in _used) {
            const uses = weight(key);
            points[key] = 25 * uses / (uses + 2);
        }
        return points;
    }

    function learn(key) {
        if (!Plugins.options.launcher.learn)
            return;
        const kept = Object.keys(_used).filter(k => weight(k) > 0.05);
        const used = {};
        for (const k of kept)
            used[k] = _used[k];
        used[key] = { uses: weight(key) + 1, at: Date.now() };
        _used = used;
        file.setText(JSON.stringify(used));
    }

    FileView {
        id: file
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/hem/launcher.json"
        blockLoading: true
        printErrors: false
        onLoaded: {
            try {
                root._used = JSON.parse(text());
            } catch (e) {
                // then it begins again
            }
        }
    }
}

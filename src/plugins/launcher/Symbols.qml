// SPDX-License-Identifier: GPL-3.0-or-later
// Emoji and other characters, from symbols/.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.plugins
import "search.js" as Search

Singleton {
    readonly property string icon: "mood"
    readonly property string hint: "Search emoji and symbols"
    readonly property string layout: "symbols"

    property var _entries: []
    property string _read           // the sets it has

    function prepare() {
        const sets = Array.from(Plugins.options.launcher.symbols);
        if (_read === sets.join())
            return;
        _read = sets.join();
        const fonts = { emoji: "emoji", nerd_font: Config.hem.icon_font };
        const weights = { signs: -5, nerd_font: -30 };
        _entries = [].concat(...sets.map(set => {
            file.path = `${Plugins.folders.launcher}/symbols/${set}.txt`;
            file.waitForJob();
            return file.text().split("\n").filter(l => l !== "").map(line => {
                const [glyph, title, also] = line.split("\t");
                // these are plain already, which saves the search a moment
                const plain = set === "emoji" ? {} : { _title: title, _also: also };
                return Object.assign(plain, { key: `symbol:${glyph}`, title, also, glyph, font: fonts[set],
                    weight: weights[set], run: () => Launch.copy(glyph) });
            });
        }));
    }

    function find(typed) {
        if (typed.trim() !== "")
            return Search.best(_entries, typed, Launch.bonuses(), 300, true);
        const points = Launch.bonuses();
        const often = Object.keys(points).filter(key => key.startsWith("symbol:"))
            .sort((a, b) => points[b] - points[a]).slice(0, 18).map(key => key.slice(7));
        const used = often.length === 0 ? [] : _entries.filter(e => often.includes(e.glyph));
        return used.sort((a, b) => often.indexOf(a.glyph) - often.indexOf(b.glyph)).concat(_entries);
    }

    FileView {
        id: file
        blockAllReads: true
    }
}

// SPDX-License-Identifier: GPL-3.0-or-later
// What sound.toml says about devices and programs: their names, which are
// hidden and their order.
pragma Singleton

import Quickshell
import qs.config

Singleton {
    function kind(node) {
        return node.isStream ? "programs" : node.isSink ? "outputs" : "inputs";
    }

    function name(node) {
        return _entry(node).name || ownName(node);
    }

    function ownName(node) {
        return (node.isStream ? node.properties["application.name"] : "") || node.description || node.name;
    }

    function hidden(node) {
        return _entry(node).hidden ?? false;
    }

    function sorted(nodes) {
        const place = node => {
            const at = _find(_entries(kind(node)), node);
            return at < 0 ? Infinity : at;
        };
        return nodes.map(node => ({ node, place: place(node) }))
            .sort((a, b) => a.place === b.place ? a.node.name.localeCompare(b.node.name) : a.place - b.place)
            .map(n => n.node);
    }

    function rename(node, to) {
        const entries = _entries(kind(node));
        entries[_claim(entries, node)][1].name = to === ownName(node) ? "" : to;
        _save(kind(node), entries);
    }

    function hide(node, yes) {
        const entries = _entries(kind(node));
        entries[_claim(entries, node)][1].hidden = yes;
        _save(kind(node), entries);
    }

    // to the other side of another one
    function movePast(node, other) {
        const entries = _entries(kind(node));
        Audio[kind(node)].forEach(n => _claim(entries, n));
        const to = _find(entries, other);
        entries.splice(to, 0, entries.splice(_find(entries, node), 1)[0]);
        _save(kind(node), entries);
    }

    function _entries(kind) {
        return Object.entries(Config.sound[kind]).map(([key, options]) => [key, Object.assign({}, options)]);
    }

    function _entry(node) {
        const entries = _entries(kind(node));
        return entries[_find(entries, node)]?.[1] ?? {};
    }

    // its own entry comes before one with a * or ?
    function _find(entries, node) {
        const id = _id(node);
        const own = entries.findIndex(([key]) => key === id);
        return own >= 0 ? own : entries.findIndex(([key]) => Config.matches(key, id) || Config.matches(key, node.name));
    }

    // The entry to change for a node. One that is also for others stays, and
    // the node gets its own in front of it.
    function _claim(entries, node) {
        const at = _find(entries, node);
        if (at < 0)
            return entries.push([_id(node), {}]) - 1;
        if (Audio[kind(node)].some(n => _id(n) !== _id(node) && _find(entries, n) === at))
            entries.splice(at, 0, [_id(node), Object.assign({}, entries[at][1])]);
        return at;
    }

    function _id(node) {
        return node.isStream ? ownName(node) : node.name;
    }

    function _save(kind, entries) {
        const section = {};
        for (const [key, options] of entries)
            section[key] = options;
        if (!Config.saveSound(Object.assign({}, Config.sound, { [kind]: section })))
            Commands.popup({ icon: "error", value: -1, text: "sound.toml has a mistake; hem check shows it" });
    }
}

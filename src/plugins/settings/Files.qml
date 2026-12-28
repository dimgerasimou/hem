// SPDX-License-Identifier: GPL-3.0-or-later
// The settings files, each with its page, and every change to them.
pragma Singleton

import QtQuick
import Quickshell
import qs.config
import qs.plugins
import "../../config/check.js" as Check
import "../../config/edit.js" as Edit

Singleton {
    id: root

    // each { name, title, icon, about, plugin, file }
    readonly property var pages: [...Array.from(Config.files, f => _page(f, false)),
        ...folders.instances.filter(f => f.file).map(f => _page(f.file, true))]

    function page(name) {
        return pages.find(p => p.name === name) ?? null;
    }
    function _page(file, plugin) {
        return {
            name: file.name,
            title: file.schema.name || nice(file.name),
            icon: file.schema.icon || "extension",
            about: file.schema.description ?? "",
            plugin, file
        };
    }

    Variants {
        id: folders
        model: Object.keys(Plugins.folders).sort()
        PluginFolder {}
    }

    function nice(key) {
        const words = key.replace(/_/g, " ");
        return words.charAt(0).toUpperCase() + words.slice(1);
    }

    // another program makes this file, as its first lines say
    function maker(file) {
        return file.text.split("\n").slice(0, 5).find(l => /^# Written by /.test(l))?.slice(2) ?? "";
    }

    // ---- options, each { file, path, schema }

    function inside(file, path, schema) {
        return Object.entries(schema.properties ?? {}).map(([key, option]) =>
            ({ file, path: [...path, key], schema: option }));
    }
    function isSection(option) {
        return option.schema.type === "object" && option.schema.properties !== undefined;
    }
    function isClick(option) {
        return /click$|^scroll_/.test(option.path[option.path.length - 1]);
    }

    readonly property var all: [].concat(...pages.map(p => _all(inside(p.file, [], p.file.schema))))
    function _all(options) {
        return [].concat(...options.map(o => isSection(o) ? _all(inside(o.file, o.path, o.schema)) : [o]));
    }
    function find(typed) {
        const words = typed.toLowerCase().split(/\s+/).filter(w => w);
        return all.filter(o => {
            const text = [page(o.file.name).title, o.file.name, o.path.join(" ").replace(/_/g, " "),
                o.schema.description ?? ""].join(" ").toLowerCase();
            return words.every(w => text.includes(w));
        });
    }

    function value(option) {
        return option.path.reduce((all, key) => all?.[key], option.file.values);
    }
    // true if the file has it
    function isSet(option) {
        return option.path.reduce((all, key) => all?.[key], option.file.data) !== undefined;
    }
    function isLast(option) {
        const entry = option.path.slice(0, -1).reduce((all, key) => all?.[key], option.file.data) ?? {};
        return Object.keys(entry).every(key => key === option.path[option.path.length - 1]);
    }
    function mistake(option, value) {
        return Check.mistake(option.schema, value);
    }

    // ---- changes

    property string said: ""            // what the last one was
    property bool failed: false
    property var _done: []              // each { file, before, after, key, time }
    readonly property bool canUndo: _done.length > 0

    function set(option, value) {
        const usual = option.schema.default;
        const isUsual = !option.own && usual !== undefined && JSON.stringify(value) === JSON.stringify(usual);
        change(option, isUsual ? undefined : value);
    }

    function change(option, value) {
        const { file, path } = option;
        // an entry of the user's own goes away with its last line
        if (value === undefined && option.inEntry && isLast(option))
            value = option.schema.default;
        const before = file.text;
        let after;
        try {
            after = Edit.edited(before || `#:schema ${file.schemaPath}\n`, path, value);
        } catch (e) {
            _say(`${file.name}.toml: ${e.message}`, true);
            return;
        }
        if (after === before)
            return;
        file.save(after);

        // a slider on its way is one change
        const key = [file.name, ...path].join("\n");
        const last = _done[_done.length - 1];
        const time = Date.now();
        const goesOn = last?.key === key && last.after === before && time - last.time < 700;
        _done = [..._done.slice(goesOn ? 0 : -99, goesOn ? -1 : undefined),
            { file, before: goesOn ? last.before : before, after, key, time }];

        const section = path.length > 1 ? `[${path.slice(0, -1).join(".")}] ` : "";
        const name = path[path.length - 1];
        _say(`${file.name}.toml: ${section}` + (value === undefined ? `${name} is not in it any more` : `${name} = ${Edit.toml(value)}`));
    }

    function undo() {
        const last = _done[_done.length - 1];
        if (!last)
            return;
        _done = _done.slice(0, -1);
        if (last.file.text !== last.after) {
            _say(`${last.file.name}.toml has changed since then, so it stays as it is`, true);
            return;
        }
        last.file.save(last.before);
        _say(`${last.file.name}.toml: undone`);
    }

    function _say(text, isBad = false) {
        failed = isBad;
        said = text;
    }
}

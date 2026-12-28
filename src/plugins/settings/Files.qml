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

    // ---- the items of the bar, each { name, title, icon, section }

    readonly property var items: {
        const own = page("bar").file;
        const made = (name, title, file, path, icon) => {
            const section = path.reduce((all, key) => all?.properties?.[key] ?? all?.additionalProperties, file?.schema);
            return { name, title, icon: section?.icon || icon, section: section ? { file, path, schema: section } : null };
        };
        const plugins = JSON.parse(Quickshell.env("HEM_ITEMS") || "[]");
        return [
            ...Array.from(Config.hemItems, name => made(name, nice(name), own, [name], "extension")),
            ...[].concat(...plugins.map(({ plugin, items }) => {
                const from = page(plugin);
                return items.map(name => made(name, nice(name), from?.file, [name], from?.icon ?? "extension"));
            })),
            ...Object.keys(own.values.custom).map(name => made(`custom.${name}`, name, own, ["custom", name],
                own.values.custom[name].icon || "terminal"))
        ];
    }
    function item(name) {
        return items.find(i => i.name === name)
            ?? { name, title: name.replace(/^custom\./, ""), icon: "help", section: null };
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
        setAll([{ option, value }]);
    }
    function change(option, value) {
        changeAll([{ option, value }]);
    }

    // several options of one file, as one change
    function setAll(changes) {
        changeAll(changes.map(({ option, value }) => {
            const usual = option.schema?.default;
            const isUsual = !option.own && usual !== undefined && JSON.stringify(value) === JSON.stringify(usual);
            // an entry of the user's own goes away with its last line
            return { option, value: isUsual && !(option.inEntry && isLast(option)) ? undefined : value };
        }));
    }
    function changeAll(changes) {
        if (changes.length === 0)
            return;
        const file = changes[0].option.file;
        const before = file.text;
        let after = before || `#:schema ${file.schemaPath}\n`;
        try {
            for (const { option, value } of changes)
                after = Edit.edited(after, option.path, value);
        } catch (e) {
            _say(`${file.name}.toml: ${e.message}`, true);
            return;
        }
        if (after === before)
            return;
        file.save(after);

        // a slider on its way is one change
        const key = [file.name, ...changes.map(c => c.option.path.join("\n"))].join("\n");
        const last = _done[_done.length - 1];
        const time = Date.now();
        const goesOn = last?.key === key && last.after === before && time - last.time < 700;
        _done = [..._done.slice(goesOn ? 0 : -99, goesOn ? -1 : undefined),
            { file, before: goesOn ? last.before : before, after, key, time }];
        _say(`${file.name}.toml: ${changes.map(_told).join(",  ")}`);
    }
    function _told({ option, value }) {
        const path = option.path;
        const section = path.length > 1 ? `[${path.slice(0, -1).join(".")}] ` : "";
        const name = path[path.length - 1];
        return section + (value === undefined ? `${name} is not in it any more` : `${name} = ${Edit.toml(value)}`);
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

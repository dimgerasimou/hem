// SPDX-License-Identifier: GPL-3.0-or-later
// The settings files, each with its page, and every change to them.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.plugins
import "../../config/check.js" as Check
import "../../config/edit.js" as Edit
import "arrange.js" as Arrange

Singleton {
    id: root

    // each { name, title, icon, about, plugin, file }
    readonly property var pages: [...Array.from(Config.files, f => _page(f, false)),
        { name: "plugins", title: "Plugins", label: "On and off", icon: "toggle_on", about: "What hem does beyond the bar and its panels.",
            plugin: false, file: Config.files[0], switches: true },
        ...folders.instances.filter(f => f.file && Object.keys(f.file.schema.properties).length > 0).map(f => _page(f.file, true))]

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

    // ---- the plugins

    // what a plugin has at the top of its page: Settings.qml after its name
    function ownPage(name) {
        const path = `${Plugins.folders[name]}/${name[0].toUpperCase()}${name.slice(1)}Settings.qml`;
        const made = Qt.createComponent(`file://${path}`);
        if (made.status === Component.Ready)
            return made;
        if (!/No such file/.test(made.errorString()))
            console.warn(made.errorString());
        return null;
    }

    readonly property var disabled: Array.from(Config.hem.disabled_plugins)

    // what turns them on and off. This one can't turn itself off.
    readonly property var switches: mains.instances.filter(m => m.text() !== "" && m.modelData !== "settings").map(m => {
        const name = m.modelData;
        const schema = folders.instances.find(f => f.modelData === name)?.file?.schema;
        return {
            path: [name],
            title: schema?.name || nice(name),
            schema: { type: "boolean", description: schema?.description ?? "" },
            get: () => !disabled.includes(name),
            set: on => root.set({ file: Config.files[0], path: ["disabled_plugins"],
                schema: Config.files[0].schema.properties.disabled_plugins },
                on ? disabled.filter(n => n !== name) : [...disabled, name])
        };
    })
    Variants {
        id: mains
        model: Object.keys(Plugins.folders).sort()
        FileView {
            required property string modelData
            path: `${Plugins.folders[modelData]}/Plugin.qml`
            blockLoading: true
            printErrors: false
        }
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

    property string pluginItems: Quickshell.env("HEM_ITEMS") || "[]"
    readonly property var items: {
        const own = page("bar").file;
        const made = (name, title, file, path, icon) => {
            const section = path.reduce((all, key) => all?.properties?.[key] ?? all?.additionalProperties, file?.schema);
            return { name, title, icon: section?.icon || icon, section: section ? { file, path, schema: section } : null };
        };
        const plugins = JSON.parse(pluginItems);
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

    readonly property var barPlaces: ["far_left", "left", "items", "center", "right", "far_right"]

    // takes it out of the bar: of the style in use, or of every one
    function offBar(name, everyStyle = false) {
        const { file } = page("bar");
        const changes = [];
        for (const style of everyStyle ? file.schema.properties.style.enum : [file.values.style]) {
            for (const key of barPlaces) {
                const entries = Array.from(file.values[style][key] ?? []);
                if ([].concat(...entries).includes(name))
                    changes.push({ option: _place(style, key), value: Arrange.moved([{ key, entries }], name, { zone: "" })[0].entries });
            }
        }
        return changes;
    }
    function putOnBar(name) {
        const { file } = page("bar");
        const style = file.values.style;
        const key = file.schema.properties[style].properties.right ? "right" : "items";
        set(_place(style, key), [...Array.from(file.values[style][key]), name]);
    }
    function _place(style, key) {
        const { file } = page("bar");
        return { file, path: [style, key], schema: file.schema.properties[style].properties[key] };
    }
    function isOnBar(name) {
        return offBar(name).length > 0;
    }

    // ---- the parts of the quick settings, each { name, title, icon, kind, description, section, plugin }

    readonly property var _quick: page("quick").file
    readonly property var _rows: Array.from(_quick.values.rows, row => Array.from(row))
    readonly property var parts: [
        ...Object.entries(_quick.schema.definitions.about).map(([name, about]) => {
            const [from, key] = (about.options ?? "").split(".");
            const file = page(from)?.file;
            return Object.assign({ name, kind: "tile" }, about,
                { section: file ? { file, path: [key], schema: file.schema.properties[key] } : null });
        }),
        ...[].concat(...JSON.parse(pluginItems).map(({ plugin, quick }) => (quick ?? []).map(part => Object.assign({ plugin }, part)))),
        ...items.filter(i => i.name.startsWith("custom.")).map(i => Object.assign({
            kind: i.section.file.values.custom[i.title].command ? "tile" : "button",
            description: "Your own item, the same on the bar and here."
        }, i))
    ]
    function part(name) {
        return parts.find(p => p.name === name) ?? { name, title: name.replace(/^custom\./, ""), icon: "help", kind: "tile", description: "" };
    }

    function setRows(rows) {
        set({ file: _quick, path: ["rows"], schema: _quick.schema.properties.rows }, rows);
    }
    // small buttons share a row, and so do up to four others
    function putInQuick(name) {
        const isButton = n => part(n).kind === "button";
        const fits = isButton(name) ? row => row.some(isButton) : row => row.length < 4 && row.every(n => part(n).kind === "tile");
        const at = _rows.map(fits).lastIndexOf(true);
        setRows(at < 0 ? [..._rows, [name]] : _rows.map((row, i) => i === at ? [...row, name] : row));
    }
    function takeFromQuick(name) {
        if (_rows.some(row => row.includes(name)))
            setRows(_rows.map(row => row.filter(n => n !== name)).filter(row => row.length > 0));
    }

    // an option that says where something of a plugin or of the user's own shows
    function where(name, title) {
        const bar = "Bar", quick = "Quick settings";
        const canBar = items.some(i => i.name === name), canQuick = parts.some(p => p.name === name);
        const get = () => [...(canBar && isOnBar(name) ? [bar] : []), ...(canQuick && _rows.some(row => row.includes(name)) ? [quick] : [])];
        return {
            path: [title], title,
            schema: { type: "array", items: { type: "string", enum: [...(canBar ? [bar] : []), ...(canQuick ? [quick] : [])] } },
            get,
            set: wanted => {
                const now = get();
                if (wanted.includes(bar) !== now.includes(bar))
                    wanted.includes(bar) ? putOnBar(name) : setAll(offBar(name));
                if (wanted.includes(quick) !== now.includes(quick))
                    wanted.includes(quick) ? putInQuick(name) : takeFromQuick(name);
            }
        };
    }
    readonly property var movable: [...new Set([...items.filter(i => !Config.hemItems.includes(i.name)), ...parts.filter(p => p.plugin)].map(i => i.name))]

    // ---- the user's own items

    function addOwn(name) {
        const { file } = page("bar");
        if (!file.values.custom[name])
            change({ file, path: ["custom", name, "command"] }, "");
    }
    // and out of everything that has it
    function removeOwn(name) {
        takeFromQuick(name);
        setAll([{ option: { file: page("bar").file, path: ["custom", name.slice(7)] } }, ...offBar(name, true)]);
    }

    // ---- options, each { file, path, schema }. One that isn't in a file has get and
    // set instead of it, and can have isSet, title and usual, what its default is.

    function inside(file, path, schema) {
        // "On and off" stands in for disabled_plugins
        return Object.entries(schema.properties ?? {}).filter(([key]) => key !== "disabled_plugins").map(([key, option]) =>
            ({ file, path: [...path, key], schema: option.from ? _oneOf(option) : option }));
    }
    // the plugins to choose from
    function _oneOf(option) {
        const there = JSON.parse(pluginItems).filter(p => p.gives.includes(option.from)).map(p => p.plugin);
        return Object.assign({}, option, { enum: ["auto", ...there] });
    }
    function isSection(option) {
        return option.schema.type === "object" && option.schema.properties !== undefined;
    }
    function isClick(option) {
        return /click$|^scroll_/.test(option.path[option.path.length - 1]);
    }

    readonly property var all: [].concat(...pages.filter(p => !p.switches).map(p => _all(inside(p.file, [], p.file.schema))))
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
        if (option.get)
            return option.get();
        return option.path.reduce((all, key) => all?.[key], option.file.values);
    }
    // true if the file has it
    function isSet(option) {
        if (option.get)
            return option.isSet?.() ?? false;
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
    property var _done: []              // each { file, before, after, key, time } or { back, text }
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
        const { file, set } = changes[0].option;
        if (set) {
            set(changes[0].value);
            return;
        }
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
        _saved = file;
        file.save(after);

        // a slider on its way is one change
        const key = [file.name, ...changes.map(c => c.option.path.join("\n"))].join("\n");
        const last = _done[_done.length - 1];
        const time = Date.now();
        const goesOn = last?.key === key && last.after === before && time - last.time < 700;
        _keep({ file, before: goesOn ? last.before : before, after, key, time }, goesOn);
        _say(`${file.name}.toml: ${changes.map(_told).join(",  ")}`);
    }
    function _told({ option, value }) {
        const path = option.path;
        const section = path.length > 1 ? `[${path.slice(0, -1).join(".")}] ` : "";
        const name = path[path.length - 1];
        return section + (value === undefined ? `${name} is not in it any more` : `${name} = ${Edit.toml(value)}`);
    }

    function _keep(change, insteadOfLast) {
        _done = [..._done.slice(insteadOfLast ? 0 : -99, insteadOfLast ? -1 : undefined), change];
    }

    // for what isn't in a file; back takes it back, if there is a way
    function did(text, back) {
        if (_undoes)
            return;
        if (back)
            _keep({ back, text }, false);
        _say(text);
    }
    property bool _undoes: false

    function undo() {
        const last = _done[_done.length - 1];
        if (!last)
            return;
        _done = _done.slice(0, -1);
        if (last.back) {
            _undoes = true;
            last.back();
            _undoes = false;
            _say(`undone: ${last.text}`);
            return;
        }
        if (last.file.text !== last.after) {
            _say(`${last.file.name}.toml has changed since then, so it stays as it is`, true);
            return;
        }
        _saved = last.file;
        last.file.save(last.before);
        _say(`${last.file.name}.toml: undone`);
    }

    property ConfigFile _saved: null
    Connections {
        target: root._saved
        function onRefused() {
            root._done = root._done.filter(d => d.file !== root._saved);
            root._say(`you aren't allowed to change ${root._saved.path}`, true);
        }
    }

    function _say(text, isBad = false) {
        failed = isBad;
        said = text;
    }
}

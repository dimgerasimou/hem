// SPDX-License-Identifier: GPL-3.0-or-later
// The plugins and what they add. bin/hem finds their folders: the ones next to
// this file, some of which can come from other packages, and your own.
pragma Singleton

import QtQuick
import Quickshell
import qs.config

Singleton {
    id: root

    // by name; your own come last, so they replace the others
    readonly property var folders: {
        const folders = {};
        for (const path of (Quickshell.env("HEM_PLUGINS") || "").split("\n").filter(p => p))
            folders[path.split("/").pop()] = path;
        return folders;
    }
    // What plugins can use: `api` goes up when a change can break some, and those made for
    // one before `oldestApi` don't work any more. README.md has the list.
    readonly property int api: 1
    readonly property int oldestApi: 1

    // the only one whose settings this program needs; see program.qml
    readonly property string alone: (Quickshell.env("HEM_PROGRAM") || "").split("/").slice(-2, -1)[0] ?? ""
    readonly property var disabled: Array.from(Config.hem.disabled_plugins)

    // the settings of each, from its own file: options.look.theme_rows
    property var options: ({})

    readonly property var running: loader.instances.filter(p => p.plugin)
    readonly property var items: [].concat(...running.map(p => Array.from(p.plugin.items)))
    readonly property var quick: Object.assign({}, ...running.map(p => p.plugin.quick))
    readonly property string quickNames: Object.keys(quick).join(" ")
    readonly property var panels: Object.assign({}, ...running.map(p => p.plugin.panels))
    readonly property var entries: [].concat(...running.map(p => Array.from(p.plugin.entries)))
    readonly property var worries: running.map(p => p.plugin.problem).filter(p => p)
    readonly property var commands: Object.assign({}, ...running.map(p => p.plugin.commands))
    readonly property var completions: Object.assign({}, ...running.map(p => p.plugin.completions))

    // The profiles or the brightness: from the plugin that controls.toml names, or
    // from the first that works.
    readonly property var profiles: _chosen("profiles", Config.controls.power_profile.plugin)
    readonly property var brightness: _chosen("brightness", Config.controls.brightness.plugin)
    function giving(part) {
        return running.filter(p => p.plugin[part] !== null);
    }
    function _chosen(part, name) {
        return giving(part).map(p => p.plugin[part])
            .find((made, i) => name === "auto" ? made.works : giving(part)[i].name === name) ?? null;
    }
    function _missing(part, name, what) {
        const there = giving(part).map(p => p.name);
        return name === "auto" || there.includes(name) ? []
            : [`controls.toml: there is no plugin "${name}" for ${what}; there are ${["auto", ...there].join(", ")}`];
    }

    function itemFile(name) {
        return running.find(p => p.plugin.items.includes(name))?.fileOf(name, "Item") ?? "";
    }
    function itemOptions(name) {
        return options[running.find(p => p.plugin.items.includes(name))?.name]?.[name];
    }
    function panel(name) {
        const from = running.find(p => name in p.plugin.panels);
        return from ? Qt.createComponent(from.fileOf(name, "Panel")) : null;
    }

    // what a part of the quick settings is
    function quickKind(part) {
        return part.text === undefined && part.on === undefined ? "button" : "tile";
    }

    function find(typed) {
        return [].concat(...running.map(p => {
            try {
                return p.plugin.find(typed);
            } catch (e) {
                console.warn(`plugin "${p.name}": ${e.message}`);
                return [];
            }
        }));
    }

    readonly property var problems: [
        ...disabled.filter(name => !folders[name]).map(name => `hem.toml: there is no plugin "${name}" to disable`),
        ..._missing("profiles", Config.controls.power_profile.plugin, "the power profiles"),
        ..._missing("brightness", Config.controls.brightness.plugin, "the brightness"),
        ...[].concat(...loader.instances.map(p => p.problem !== "" ? [`plugin "${p.name}": ${p.problem}`]
            : p.file ? Config.describe(p.file) : []))
    ]
    Component.onCompleted: Config.plugins = root

    Variants {
        id: loader
        model: Object.keys(root.folders).filter(name => root.alone ? name === root.alone : !root.disabled.includes(name))
        PluginFolder {}
    }
}

// SPDX-License-Identifier: GPL-3.0-or-later
// One plugin: reads its settings and starts it. If something is wrong with it,
// it is left out and the rest of hem goes on.

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "mistake.js" as File

Scope {
    id: root

    required property string modelData
    readonly property string name: modelData
    readonly property string path: Plugins.folders[name] ?? ""

    property var plugin: null
    property string problem: ""
    property ConfigFile file: null

    function fileOf(name, kind) {
        return `file://${path}/${name[0].toUpperCase()}${name.slice(1)}${kind}.qml`;
    }

    Component.onCompleted: {
        problem = Config.files.some(f => f.name === name) ? `hem has a ${name}.toml of its own, so it needs another name`
            : readOptions() || (Plugins.alone ? "" : checkApi() || start());
    }

    // these return what is wrong, or ""

    function readOptions() {
        const text = optionsFile.text();
        try {
            if (text !== "" && JSON.parse(text))
                file = settings.createObject(root);
        } catch (e) {
            return `options.json: ${e.message}`;
        }
        return "";
    }

    function checkApi() {
        const api = /^\s*api:\s*(\d+)/m.exec(mainFile.text())?.[1] ?? Plugins.api;
        return api > Plugins.api ? "it is for a newer hem, so update hem"
            : api < Plugins.oldestApi ? "it is for an older hem, so it needs an update itself" : "";
    }

    function start() {
        const main = Qt.createComponent(`file://${path}/Plugin.qml`);
        const wrong = File.mistake(main, path);
        if (wrong)
            return wrong;
        const made = main.createObject(root);
        if (!(made instanceof Plugin)) {
            made?.destroy();
            return "Plugin.qml has to be a Plugin { }";
        }
        const parts = [...made.items.map(name => fileOf(name, "Item")),
            ...Object.keys(made.panels).map(name => fileOf(name, "Panel"))];
        for (const part of parts) {
            const wrong = File.mistake(Qt.createComponent(part), path);
            if (wrong) {
                made.destroy();
                return wrong;
            }
        }
        plugin = made;
        return "";
    }

    FileView {
        id: optionsFile
        path: `${root.path}/options.json`
        blockLoading: true
        printErrors: false
    }
    FileView {
        id: mainFile
        path: `${root.path}/Plugin.qml`
        blockLoading: true
        printErrors: false
    }
    Component {
        id: settings
        ConfigFile {
            name: root.name
            schemaPath: optionsFile.path
            onValuesChanged: share()
            Component.onCompleted: share()      // the plugin may need them as it starts
            function share() {
                Plugins.options = Object.assign({}, Plugins.options, { [root.name]: values });
            }
        }
    }
}

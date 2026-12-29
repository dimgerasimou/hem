// SPDX-License-Identifier: GPL-3.0-or-later
// One settings file, read again whenever it is saved.

import QtQuick
import Quickshell
import Quickshell.Io
import "toml.js" as TomlLibrary
import "check.js" as Check
import "write.js" as Write

QtObject {
    id: root

    required property string name
    property string schemaPath: Quickshell.shellPath(`schema/${name}.json`)
    // a plugin can have its file elsewhere, as the settings of another program
    readonly property string path: !schema.file ? `${Config.folder}/${name}.toml`
        : schema.file.replace(/^~\/\.config\//, `${Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"}/`)
    property var values: Check.defaults(schema)
    property var problems: []   // { line, message }

    property string text: ""
    property var data: ({})     // what the file says, without the defaults
    property bool broken: false // it isn't valid TOML
    property bool started: false // it was read once; until then there are only the defaults
    signal refused()            // it couldn't be written

    readonly property var schema: Check.resolved(JSON.parse(schemaFile.text()))

    readonly property FileView schemaFile: FileView {
        path: root.schemaPath
        blockLoading: true
    }

    readonly property FileView file: FileView {
        path: root.path
        // written in place, so it keeps its owner, and its folder can be anyone's
        atomicWrites: !root.schema.file
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.parse(text())
        onLoadFailed: root.parse("")
        onSaveFailed: {
            root.parse(root._before);
            root.refused();
        }
    }

    function write(data) {
        save(Write.toml(name, data));
    }

    property string _before: ""
    function save(text) {
        _before = root.text;
        file.setText(text);
        parse(text);
    }

    // A file that isn't valid TOML changes nothing until it is fixed.
    function parse(text) {
        _read(text);
        started = true;
    }
    function _read(text) {
        root.text = text;
        let data;
        try {
            data = TomlLibrary.Toml.parse(text);
        } catch (e) {
            const reason = e.message.split("\n")[0].replace("Invalid TOML document: ", "");
            broken = true;
            problems = [{ line: e.line ?? 0, message: `can't be read: ${reason}` }];
            return;
        }
        broken = false;
        root.data = data;
        const result = Check.read(schema, data, text);
        values = result.values;
        problems = result.problems;
    }
}

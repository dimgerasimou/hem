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
    property var values: Check.defaults(schema)
    property var problems: []   // { line, message }

    property string text: ""
    property var data: ({})     // what the file says, without the defaults
    property bool broken: false // it isn't valid TOML

    readonly property var schema: Check.resolved(JSON.parse(schemaFile.text()))

    readonly property FileView schemaFile: FileView {
        path: root.schemaPath
        blockLoading: true
    }

    readonly property FileView file: FileView {
        path: `${Config.folder}/${root.name}.toml`
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.parse(text())
        onLoadFailed: root.parse("")
    }

    function write(data) {
        save(Write.toml(name, data));
    }

    function save(text) {
        file.setText(text);
        parse(text);
    }

    // A file that isn't valid TOML changes nothing until it is fixed.
    function parse(text) {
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

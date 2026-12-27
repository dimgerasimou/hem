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
    property var values: Check.defaults(schema)
    property var problems: []   // { line, message }
    signal read()

    readonly property var schema: Check.resolved(JSON.parse(schemaFile.text()))

    readonly property FileView schemaFile: FileView {
        path: Quickshell.shellPath(`schema/${root.name}.json`)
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
        const text = Write.toml(name, data);
        file.setText(text);
        parse(text);
    }

    // A file that isn't valid TOML changes nothing until it is fixed.
    function parse(text) {
        let data;
        try {
            data = TomlLibrary.Toml.parse(text);
        } catch (e) {
            const reason = e.message.split("\n")[0].replace("Invalid TOML document: ", "");
            problems = [{ line: e.line ?? 0, message: `can't be read: ${reason}` }];
            read();
            return;
        }
        const result = Check.read(schema, data, text);
        values = result.values;
        problems = result.problems;
        read();
    }
}

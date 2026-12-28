// SPDX-License-Identifier: GPL-3.0-or-later
// A choice for a script, from `hem menu`. It waits for the answer, which is
// empty when nothing was chosen.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "search.js" as Search

Singleton {
    id: root

    readonly property string icon: "search"
    property string hint
    readonly property string layout: "list"

    property string _folder         // with the lines, and where the answer goes
    property var _entries: []

    function start(folder, prompt) {
        close();
        _folder = folder;
        hint = prompt.trim();
        file.path = `${folder}/lines`;
        _entries = file.text().split("\n").filter(l => l !== "").map(line => {
            const [title, note] = line.split("\t");
            return { key: "", title, note: note ?? "", also: note ?? "", icon: "", run: () => root._answer(line) };
        });
    }

    function close() {
        if (_folder !== "")
            _answer("");
    }

    function find(typed) {
        return typed.trim() === "" ? _entries : Search.best(_entries, typed, {}, 1000);
    }

    // the answer when nothing is chosen
    function refuse(folder) {
        _write(folder, "");
    }

    function _answer(line) {
        _write(_folder, line);
        _folder = "";
        _entries = [];
    }

    function _write(folder, line) {
        Quickshell.execDetached(["sh", "-c", '[ -p "$1/answer" ] && printf "%s\\n" "$2" > "$1/answer"', "sh", folder, line]);
    }

    FileView {
        id: file
        blockAllReads: true
    }
}

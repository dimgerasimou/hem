// SPDX-License-Identifier: GPL-3.0-or-later
// What was copied, from cliphist.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

Singleton {
    id: root

    readonly property string icon: "content_paste"
    readonly property string hint: "Search the clipboard"
    readonly property string layout: "tall"
    // where the pictures go meanwhile
    readonly property string folder: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/hem-clipboard"

    property var _entries: []
    property bool _listed: false
    readonly property string empty: _listed && _entries.length === 0 ? "Nothing copied yet" : ""
    readonly property bool clearable: _entries.length > 0

    function clear() {
        Compositor.run("cliphist wipe");
        _entries = [];
    }

    function prepare() {
        tidy.stop();
        list.running = true;
    }

    function close() {
        tidy.restart();
    }

    // not at once, because it is often opened again
    Timer {
        id: tidy
        interval: 5000
        onTriggered: Quickshell.execDetached(["rm", "-rf", root.folder])
    }

    function find(typed) {
        const words = typed.toLowerCase().split(/\s+/);
        return _entries.filter(e => words.every(w => e.plain.includes(w)));
    }

    function _entry(line) {
        const [id] = line.split("\t", 1);
        const text = line.slice(id.length + 1).trim();
        const picture = text.match(/^\[\[ binary data (.+) (png|jpe?g|gif|bmp|webp) (\d+)x(\d+) \]\]$/);
        const title = picture ? "Picture" : text;
        const note = picture ? `${picture[3]} × ${picture[4]}, ${picture[1]}` : "";
        return {
            key: "", title, note,
            icon: picture ? "image" : /^https?:\/\/\S+$/.test(text) ? "link" : "notes",
            clip: picture ? id : "",
            plain: `${title} ${note}`.toLowerCase(),
            run: () => Compositor.run(`cliphist decode ${id} | wl-copy`),
            remove: () => {
                Compositor.run(`printf '${id}\\t' | cliphist delete`);
                root._entries = root._entries.filter(e => e.id !== id);
            },
            id
        };
    }

    Process {
        id: list
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                root._entries = text.split("\n").filter(l => /^\d+\t/.test(l)).map(root._entry);
                root._listed = true;
            }
        }
    }
}

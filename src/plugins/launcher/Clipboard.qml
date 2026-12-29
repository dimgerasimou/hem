// SPDX-License-Identifier: GPL-3.0-or-later
// What was copied, from cliphist, below what is pinned. A pin is a copy of its own,
// so it stays when cliphist forgets it.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import "search.js" as Search

Singleton {
    id: root

    readonly property string icon: "content_paste"
    readonly property string hint: "Search the clipboard"
    readonly property string layout: "tall"
    // where the pictures go meanwhile
    readonly property string folder: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/hem-clipboard"

    property var _copied: []
    readonly property var _entries: _pinned.concat(_copied.filter(e => !_pinned.some(p => p.plain === e.plain && (p.id === e.id || e.plain.length < 100))))
    property bool _listed: false
    readonly property string empty: _listed && _entries.length === 0 ? "Nothing copied yet" : ""
    readonly property bool clearable: _copied.length > 0

    function clear() {
        Compositor.run("cliphist wipe");
        _copied = [];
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
                root._copied = root._copied.filter(e => e.id !== id);
            },
            pin: () => root._pin(id, title, note, !!picture),
            pinned: false,
            id
        };
    }

    // ---- pins: a file for each, and one that says what they are

    readonly property string _pins: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/hem/pins"
    property var _kept: []          // { name, id, title, note, picture }, the newest first
    readonly property var _pinned: _kept.map(kept => {
        const path = `${_pins}/${kept.name}`;
        const unpin = () => {
            root._keep(root._kept.filter(k => k !== kept));
            Quickshell.execDetached(["rm", "-f", "--", path]);
        };
        return {
            key: "", title: kept.title, note: kept.note,
            icon: "keep",
            clip: kept.picture ? path : "",
            plain: `${kept.title} ${kept.note}`.toLowerCase(),
            run: () => Compositor.run(`wl-copy < ${Search.quote(path)}`),
            remove: unpin,
            pin: unpin,
            pinned: true,
            id: kept.id
        };
    })

    function _pin(id, title, note, picture) {
        if (writer.running)
            return;
        writer.kept = { name: String(Date.now()), id, title, note, picture };
        writer.running = true;
    }
    Process {
        id: writer
        property var kept: ({ name: "", id: "" })
        command: ["sh", "-c", 'umask 077; mkdir -p "$1" && cliphist decode "$2" > "$1/$3"', "sh", root._pins, kept.id, kept.name]
        onExited: code => {
            if (code === 0)
                root._keep([kept, ...root._kept]);
        }
    }
    function _keep(kept) {
        _kept = kept;
        Quickshell.execDetached(["sh", "-c", 'umask 077; mkdir -p "$1" && printf %s "$2" > "$1/pins.new" && mv "$1/pins.new" "$1/pins.json"',
            "sh", _pins, JSON.stringify(kept)]);
    }
    FileView {
        path: `${root._pins}/pins.json`
        blockLoading: true
        printErrors: false
        onLoaded: {
            try {
                root._kept = JSON.parse(text());
            } catch (e) {
                console.warn(`can't read ${path}: ${e.message}`);
            }
        }
    }

    Process {
        id: list
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                root._copied = text.split("\n").filter(l => /^\d+\t/.test(l)).map(root._entry);
                root._listed = true;
            }
        }
    }
}

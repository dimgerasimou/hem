// SPDX-License-Identifier: GPL-3.0-or-later
// The settings, from ~/.config/hem/*.toml. A new file needs a schema in
// src/schema, a ConfigFile here and a property for its values.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property string folder: Quickshell.env("HEM_CONFIG")
        || (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/hem"

    readonly property var hem: hemFile.values
    readonly property var theme: themeFile.values
    readonly property var popup: popupFile.values
    readonly property var power: powerFile.values
    readonly property var controls: controlsFile.values

    readonly property list<ConfigFile> files: [
        ConfigFile { id: hemFile; name: "hem"; onRead: report.restart() },
        ConfigFile { id: themeFile; name: "theme"; onRead: report.restart() },
        ConfigFile { id: popupFile; name: "popup"; onRead: report.restart() },
        ConfigFile { id: powerFile; name: "power"; onRead: report.restart() },
        ConfigFile { id: controlsFile; name: "controls"; onRead: report.restart() }
    ]

    // every mistake as "popup.toml, line 3: ..."
    readonly property var problems: [].concat(...Array.from(files, f => f.problems.map(p =>
        `${f.name}.toml${p.line ? ", line " + p.line : ""}: ${p.message}`)))
    property string _reported: ""

    // pixels, after "scale"
    function px(size) {
        return Math.round(size * hem.scale);
    }

    // The user's name for something, from [names]; "found" is everything it
    // is known by, and the last one is used when nothing matches.
    function nameOf(...found) {
        for (const pattern in hem.names) {
            const parts = pattern.split("*").map(p => p.replace(/[.+?^${}()|[\]\\]/g, "\\$&"));
            const matches = new RegExp(`^${parts.join(".*")}$`, "i");
            if (found.some(f => matches.test(f)))
                return hem.names[pattern];
        }
        return found[found.length - 1];
    }

    // editors may save in several steps, so wait for the last one
    Timer {
        id: report
        interval: 150
        onTriggered: {
            const text = root.problems.join("\n");
            if (text === root._reported)
                return;
            root._reported = text;
            if (text === "")
                return;
            console.warn(text);
            Quickshell.execDetached(["notify-send", "-a", "hem", "-i", "dialog-warning",
                "-h", "string:x-canonical-private-synchronous:hem-config", "hem settings", text]);
        }
    }
}

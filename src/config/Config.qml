// SPDX-License-Identifier: GPL-3.0-or-later
// The settings, from ~/.config/hem/*.toml. A new file needs a schema in
// src/schema, a ConfigFile here and a property for its values.
pragma Singleton

import QtQuick
import Quickshell
import "edit.js" as Edit

Singleton {
    id: root

    readonly property string folder: Quickshell.env("HEM_CONFIG")
        || (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/hem"

    readonly property var hem: hemFile.values
    readonly property var theme: themeFile.values
    readonly property var bar: barFile.values
    readonly property var popup: popupFile.values
    readonly property var quick: quickFile.values
    readonly property var panels: panelsFile.values
    readonly property var notifications: notificationsFile.values
    readonly property var sound: soundFile.values
    readonly property var controls: controlsFile.values

    // before that, a value that changes only comes from its file
    readonly property bool controlsStarted: controlsFile.started

    readonly property list<ConfigFile> files: [
        ConfigFile { id: hemFile; name: "hem" },
        ConfigFile { id: barFile; name: "bar" },
        ConfigFile { id: quickFile; name: "quick" },
        ConfigFile { id: popupFile; name: "popup" },
        ConfigFile { id: notificationsFile; name: "notifications" },
        ConfigFile { id: panelsFile; name: "panels" },
        ConfigFile { id: soundFile; name: "sound" },
        ConfigFile { id: controlsFile; name: "controls" },
        ConfigFile { id: themeFile; name: "theme" }
    ]

    // the items on the bar, in no order
    readonly property var barItems: [].concat(...["far_left", "left", "center", "right", "far_right", "items"]
        .map(place => [].concat(...Array.from(bar[bar.style][place] ?? []))))
    readonly property var hemItems: barFile.schema.definitions.item.anyOf[0].enum

    // the parts of the quick settings, and what hem has for them: { title, icon, kind, description }
    readonly property var quickItems: [].concat(...Array.from(quick.rows, row => Array.from(row)))
    readonly property var quickParts: quickFile.schema.definitions.about

    // the user's own ones, on either
    readonly property var customItems: [...barItems, ...quickItems].filter((name, i, all) =>
        name.startsWith("custom.") && all.indexOf(name) === i).map(name => name.slice(7))

    property var plugins: null      // the Plugins, once they have started

    property string compositorProblem: ""

    // every mistake as "popup.toml, line 3: ..."
    readonly property var problems: [].concat(...Array.from(files, f => describe(f)),
        customItems.filter(name => !bar.custom[name]).map(name =>
            `bar.toml: "custom.${name}" needs a section [custom.${name}]`),
        _unknown(barItems, knownItems).map(name => `bar.toml: there is no item "${name}"; there are ${knownItems.join(", ")}`),
        _unknown(quickItems, knownParts).map(name => `quick.toml: there is no part "${name}"; there are ${knownParts.join(", ")}`),
        compositorProblem || [],
        plugins?.problems ?? [])
    onProblemsChanged: report.restart()

    readonly property var knownItems: [...hemItems, ...plugins?.items ?? []]
    readonly property var knownParts: [...Object.keys(quickParts), ...(plugins?.quickNames ?? "").split(" ").filter(name => name)]
    function _unknown(names, known) {
        return names.filter(name => !name.startsWith("custom.") && !known.includes(name));
    }

    function describe(file) {
        return file.problems.map(p => `${file.name}.toml${p.line ? ", line " + p.line : ""}: ${p.message}`);
    }
    property string _reported: ""

    // pixels, after "scale"
    function px(size) {
        return Math.round(size * hem.scale);
    }

    // Changes one option in its file; the rest of the file stays as it is.
    function change(name, path, value) {
        const file = files.find(f => f.name === name);
        try {
            file.save(Edit.edited(file.text, path, value));
        } catch (e) {
            console.warn(`${name}.toml: ${e.message}`);
        }
    }

    // Returns false, and saves nothing, when the file has mistakes: they would
    // be lost with everything near them.
    function saveSound(values) {
        if (soundFile.problems.length > 0)
            return false;
        soundFile.write(values);
        return true;
    }

    // The user's name for something, from [names]; "found" is everything it
    // is known by, and the last one is used when nothing matches.
    function nameOf(...found) {
        for (const pattern in hem.names) {
            if (found.some(f => matches(pattern, f)))
                return hem.names[pattern];
        }
        return found[found.length - 1];
    }

    // * stands for anything, ? for one character
    function matches(pattern, text) {
        const plain = pattern.replace(/[.+^${}()|[\]\\]/g, "\\$&");
        return new RegExp(`^${plain.replace(/\*/g, ".*").replace(/\?/g, ".")}$`, "i").test(text);
    }

    // editors may save in several steps, so wait for the last one
    Timer {
        id: report
        interval: 150
        onTriggered: {
            const text = root.problems.join("\n");
            if (!root.plugins || text === root._reported || Quickshell.env("HEM_PROGRAM"))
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

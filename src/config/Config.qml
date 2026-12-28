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
    readonly property var bar: barFile.values
    readonly property var popup: popupFile.values
    readonly property var power: powerFile.values
    readonly property var launcher: launcherFile.values
    readonly property var panels: panelsFile.values
    readonly property var notifications: notificationsFile.values
    readonly property var overview: overviewFile.values
    readonly property var password: passwordFile.values
    readonly property var timers: timersFile.values
    readonly property var sound: soundFile.values
    readonly property var controls: controlsFile.values

    readonly property list<ConfigFile> files: [
        ConfigFile { id: hemFile; name: "hem" },
        ConfigFile { id: themeFile; name: "theme" },
        ConfigFile { id: barFile; name: "bar" },
        ConfigFile { id: launcherFile; name: "launcher" },
        ConfigFile { id: panelsFile; name: "panels" },
        ConfigFile { id: soundFile; name: "sound" },
        ConfigFile { id: notificationsFile; name: "notifications" },
        ConfigFile { id: timersFile; name: "timers" },
        ConfigFile { id: passwordFile; name: "password" },
        ConfigFile { id: popupFile; name: "popup" },
        ConfigFile { id: overviewFile; name: "overview" },
        ConfigFile { id: powerFile; name: "power" },
        ConfigFile { id: controlsFile; name: "controls" }
    ]

    // the items on the bar, in no order
    readonly property var barItems: [].concat(...["left", "center", "right", "items"]
        .map(place => [].concat(...Array.from(bar[bar.style][place] ?? []))))
    readonly property var hemItems: barFile.schema.definitions.item.anyOf[0].enum
    readonly property var customItems: barItems.filter(name => name.startsWith("custom.")).map(name => name.slice(7))

    property var plugins: null      // the Plugins, once they have started

    // every mistake as "popup.toml, line 3: ..."
    readonly property var problems: [].concat(...Array.from(files, f => describe(f)),
        customItems.filter(name => !bar.custom[name]).map(name =>
            `bar.toml: "custom.${name}" needs a section [custom.${name}]`),
        unknownItems.map(name => `bar.toml: there is no item "${name}"; there are ${knownItems.join(", ")}`),
        plugins?.problems ?? [])
    onProblemsChanged: report.restart()

    readonly property var knownItems: [...hemItems, ...plugins?.items ?? []]
    readonly property var unknownItems: barItems.filter(name => !name.startsWith("custom.") && !knownItems.includes(name))

    function describe(file) {
        return file.problems.map(p => `${file.name}.toml${p.line ? ", line " + p.line : ""}: ${p.message}`);
    }
    property string _reported: ""

    // pixels, after "scale"
    function px(size) {
        return Math.round(size * hem.scale);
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
            if (!root.plugins || text === root._reported || Quickshell.env("HEM_PASSWORD"))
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

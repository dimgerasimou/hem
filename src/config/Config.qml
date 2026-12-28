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
        ConfigFile { id: hemFile; name: "hem"; onRead: report.restart() },
        ConfigFile { id: themeFile; name: "theme"; onRead: report.restart() },
        ConfigFile { id: barFile; name: "bar"; onRead: report.restart() },
        ConfigFile { id: launcherFile; name: "launcher"; onRead: report.restart() },
        ConfigFile { id: panelsFile; name: "panels"; onRead: report.restart() },
        ConfigFile { id: soundFile; name: "sound"; onRead: report.restart() },
        ConfigFile { id: notificationsFile; name: "notifications"; onRead: report.restart() },
        ConfigFile { id: timersFile; name: "timers"; onRead: report.restart() },
        ConfigFile { id: passwordFile; name: "password"; onRead: report.restart() },
        ConfigFile { id: popupFile; name: "popup"; onRead: report.restart() },
        ConfigFile { id: overviewFile; name: "overview"; onRead: report.restart() },
        ConfigFile { id: powerFile; name: "power"; onRead: report.restart() },
        ConfigFile { id: controlsFile; name: "controls"; onRead: report.restart() }
    ]

    // the items on the bar, in no order
    readonly property var barItems: [].concat(...["left", "center", "right", "items"]
        .map(place => [].concat(...Array.from(bar[bar.style][place] ?? []))))
    readonly property var customItems: barItems.filter(name => name.startsWith("custom.")).map(name => name.slice(7))

    // every mistake as "popup.toml, line 3: ..."
    readonly property var problems: [].concat(...Array.from(files, f => f.problems.map(p =>
        `${f.name}.toml${p.line ? ", line " + p.line : ""}: ${p.message}`)),
        customItems.filter(name => !bar.custom[name]).map(name =>
            `bar.toml: "custom.${name}" needs a section [custom.${name}]`))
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
            if (text === root._reported || Quickshell.env("HEM_PASSWORD"))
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

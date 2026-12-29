// SPDX-License-Identifier: GPL-3.0-or-later
// The quick settings: rows of parts, as quick.toml says. The networks, the
// Bluetooth devices and how warm the night light is open in its place.

import QtQuick
import Quickshell
import qs.config
import qs.services

PanelContent {
    id: panel

    readonly property int across: Config.px(Config.quick.width)
    readonly property string monitor: QsWindow.window?.screen?.name ?? ""
    property string page: ""            // "wifi", "bluetooth", "night_light" or the first one
    property bool unfolded: false       // the brightness of everything

    function reset() {
        page = "";
        unfolded = false;
        Compositor.readNightLight();
        for (const screen of Quickshell.screens)
            Brightness.read(screen.name);
        Brightness.read("kbd");
    }

    Keys.onEscapePressed: event => {
        event.accepted = page !== "";
        page = "";
    }

    function run(part) {
        if (!part.run) {
            open(part);
            return;
        }
        part.run();
        if (part.kind === "button")
            done();
    }
    function open(part) {
        if (part.page)
            page = part.page;
        else if (part.panel)
            Commands.run(`panel ${part.panel} ${monitor}`);
    }

    spacing: Config.px(10)

    QuickParts { id: parts }
    PanelHeading {
        visible: panel.page === "" && Config.quickItems.length === 0
        text: "Nothing is chosen in quick.toml"
    }
    Repeater {
        model: Config.quick.rows
        QuickRow {
            required property var modelData
            visible: panel.page === "" && shown.length > 0
            width: panel.across
            quick: panel
            known: parts.all
            names: Array.from(modelData)
        }
    }

    WifiList {
        visible: panel.page === "wifi"
        across: panel.across
        open: visible && panel.open
        onBack: panel.page = ""
    }
    BluetoothList {
        visible: panel.page === "bluetooth"
        across: panel.across
        onBack: panel.page = ""
    }
    NightLight {
        visible: panel.page === "night_light"
        width: panel.across
        onBack: panel.page = ""
    }
}

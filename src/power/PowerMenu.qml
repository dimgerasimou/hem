// SPDX-License-Identifier: GPL-3.0-or-later
// The power menu: what is open, chosen and run. PowerScreen draws it.

import QtQuick
import Quickshell
import qs.common
import qs.config
import qs.services

Scope {
    id: root

    property bool open: false
    property string monitor     // the one with the buttons; the rest only dim
    property string selected
    property string asking      // the button that waits for a second press
    property bool moved         // since it opened
    property bool forward       // which way it last moved
    property string uptime

    readonly property var buttons: Config.power.buttons
    readonly property int at: buttons.indexOf(selected)
    readonly property bool still: !moved || Config.power.animation === "none"
    readonly property bool fluid: Config.power.animation === "fluid"
    readonly property bool fades: Config.power.animation === "fade"
    readonly property var names: ({ lock: "Lock", logout: "Log out", suspend: "Suspend",
        hibernate: "Hibernate", reboot: "Reboot", shutdown: "Shut down" })

    readonly property string entrance: Config.power.style === "dock" ? Placement.entrance(Config.power) : "fade"
    onEntranceChanged: {
        Compositor.animate("hem-power", "fade");
        Compositor.animate("hem-power-buttons", entrance);
    }

    onSelectedChanged: asking = ""

    function label(name) {
        return name === asking ? "Sure?" : names[name] ?? "";
    }

    function show() {
        monitor = Monitors.active;
        uptime = Person.uptime();
        moved = false;
        selected = buttons[0] ?? "";
        asking = "";
        open = true;
    }

    function move(by) {
        select(buttons[(at + by + buttons.length) % buttons.length] ?? "");
    }

    function select(name) {
        // the mouse chooses the same button over and over
        if (name === selected)
            return;
        moved = true;
        forward = buttons.indexOf(name) > at;
        selected = name;
    }

    function choose(name) {
        select(name);
        if (Config.power.confirm.includes(name) && asking !== name) {
            asking = name;
            return;
        }
        run(name);
    }

    function run(name) {
        open = false;
        leave.command = Config.power.commands[name];
        leave.restart();
    }

    // lets the menu disappear first: a lock screen may take a picture
    Timer {
        id: leave
        property string command
        interval: 250
        onTriggered: Compositor.run(command)
    }

    Connections {
        target: Commands
        function onPower(what) {
            if (what in Config.power.commands)
                root.run(what);
            else if (what === "close" || what === "toggle" && root.open)
                root.open = false;
            else if (!root.open)
                root.show();
        }
    }

    Variants {
        model: root.open ? Quickshell.screens : []
        PowerScreen {
            required property var modelData
            screen: modelData
            menu: root
        }
    }
}

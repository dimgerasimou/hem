// SPDX-License-Identifier: GPL-3.0-or-later
// The popup: what it shows for, and where. Something new to show is one more
// block of Connections here, and its name in src/schema/popup.json.

import QtQuick
import Quickshell
import qs.common
import qs.config
import qs.services

Scope {
    id: root

    required property var bar     // the Bar

    // { icon, text, value (percent, -1 for none), max, faded, monitor,
    //   adjust: the command for "up" or "down" when it is scrolled }
    property var content: ({})
    property string kind: ""
    property bool visible: false

    readonly property string entrance: Placement.entrance(Config.popup)
    onEntranceChanged: Compositor.animate("hem-popup", entrance)

    // what an open panel shows itself
    readonly property var _seen: ({
        sound: ["volume", "microphone"],
        quick: Config.quickItems.map(name => name === "profiles" ? "profile" : name),
        notifications: ["dnd"]
    })[Commands.openPanel] ?? []

    function show(kind, what) {
        if (!Silence.on && !_seen.includes(kind) && Config.popup.show.includes(kind))
            present(kind, what);
    }

    function present(kind, what) {
        if (!Config.popup.enabled)
            return;
        root.kind = kind;
        content = Object.assign({ icon: "info", text: "", value: -1, max: 100, faded: false,
            monitor: Monitors.active, adjust: null }, what);
        visible = true;
        hide.restart();
    }

    function showOn(screen) {
        const wanted = Config.popup.monitor;
        if (kind !== "" && !Config.popup.show_in_fullscreen.includes(kind) && Compositor.isFullscreen(screen.name))
            return false;
        return wanted === "all" || Monitors.matches(screen, wanted === "active" ? content.monitor : wanted);
    }

    // true if the bar there shows it, but not under something else or a fullscreen window
    function insideBar(screen) {
        return bar.showsPopup(screen) && bar.noticesOn(screen).length === 0 && !Commands.inIsland
            && !Compositor.isFullscreen(screen.name) && showOn(screen);
    }

    Timer {
        id: hide
        interval: Config.popup.timeout * 1000
        onTriggered: root.visible = false
    }

    Variants {
        model: Quickshell.screens
        PopupCard {
            required property var modelData
            screen: modelData
            visible: root.visible && root.showOn(modelData) && !root.insideBar(modelData)
            content: root.content
        }
    }

    // ---- what it shows for

    Connections {
        target: Audio.output
        function onLevelChanged() { root.volume(); }
        function onMuteChanged() { root.volume(); }
        function onAsked() { root.volume(); }
        function onDeviceChanged() {
            root.show("output", { icon: Icons.device(Audio.output.node), text: Audio.output.name });
        }
    }

    // Calls adjust the microphone's level by themselves all the time, so only
    // muting and the commands count.
    Connections {
        target: Audio.input
        function onMuteChanged() { root.microphone(); }
        function onAsked() { root.microphone(); }
        function onDeviceChanged() {
            root.show("input", { icon: "microphone", text: Audio.input.name });
        }
    }

    Connections {
        target: Brightness
        function onChanged(monitor, percent) {
            const screen = Quickshell.screens.some(s => s.name === monitor);
            root.show("brightness", {
                icon: screen ? "brightness" : "keyboard",
                // on the monitor itself there is no need to say which one
                text: screen && Config.popup.monitor !== "active" ? Monitors.nameOf(monitor) : "",
                value: percent,
                monitor: screen ? monitor : Monitors.active,
                adjust: way => `brightness ${way} ${monitor}`
            });
        }
        function onFailed(monitor) {
            root.show("brightness", { icon: "brightness", text: `Can't change ${Monitors.nameOf(monitor)}` });
        }
    }

    Connections {
        target: Compositor
        function onLanguageSwitched() {
            root.show("language", { icon: "language", text: Config.nameOf(Compositor.language) });
        }
    }

    Connections {
        target: Locks
        function onChanged(lock, on) {
            const name = { caps: "Caps", num: "Num", scroll: "Scroll" }[lock];
            root.show("locks", { icon: lock, text: `${name} Lock ${on ? "on" : "off"}`, faded: !on });
        }
    }

    Connections {
        target: Commands
        function onPopup(content) { root.show("custom", content); }
        function onPanel() { root.visible = false; }
    }

    // The profile often follows the charger; then one popup tells both.
    Connections {
        target: Power
        function onChargerChanged() {
            root._charger = Date.now();
            root.power();
        }
        function onProfileSwitched() {
            root._profile = Date.now();
            root.power();
        }
        function onProfileAsked() {
            root.show("profile", { icon: Icons.profile(Power.wanted), text: Power.profileName(Power.wanted) });
        }
        function onBatteryLow() {
            root.show("battery", { icon: "battery-low", text: "Battery low", value: Power.percent });
        }
    }

    Connections {
        target: DoNotDisturb
        function onChanged() {
            root.toggled("dnd", DoNotDisturb.on ? "bell-sleep" : "bell", "Do not disturb", DoNotDisturb.on);
        }
    }

    Connections {
        target: Caffeine
        function onChanged() { root.toggled("caffeine", "coffee", "Caffeine", Caffeine.on); }
        function onFailed() { root.show("caffeine", { icon: "coffee", text: "Caffeine couldn't start" }); }
    }

    // the last popup before the silence, and the first one after
    Connections {
        target: Silence
        function onChanged() {
            root.present("", { icon: Silence.on ? "eye-off" : "eye", text: `Popups ${Silence.on ? "off" : "on"}`,
                faded: Silence.on });
        }
    }

    property double _charger: 0
    property double _profile: 0

    function power() {
        const recent = time => Date.now() - time < 3000;
        const charger = recent(_charger) && Config.popup.show.includes("charger");
        const profile = recent(_profile) && Config.popup.show.includes("profile");
        const name = Power.profileName(Power.profile);
        if (charger)
            show("charger", { icon: Power.onBattery ? "battery" : "charger",
                text: (Power.onBattery ? "On battery" : "Plugged in") + (profile ? ` · ${name}` : ""),
                value: Power.percent });
        else if (profile)
            show("profile", { icon: Icons.profile(Power.profile), text: name });
    }

    function toggled(kind, icon, name, on) {
        show(kind, { icon: icon, text: `${name} ${on ? "on" : "off"}`, faded: !on });
    }

    function volume() {
        const o = Audio.output;
        show("volume", { icon: Icons.volume(o.percent, o.muted), value: o.percent,
            max: Math.max(100, o.max), faded: o.muted,
            adjust: way => `volume ${way}` });
    }

    function microphone() {
        const i = Audio.input;
        show("microphone", { icon: i.muted ? "microphone-off" : "microphone", value: i.percent, faded: i.muted,
            adjust: way => `microphone ${way}` });
    }
}

// SPDX-License-Identifier: GPL-3.0-or-later
// Everything hem asks of Hyprland, and the only file that knows it is
// Hyprland. The rest of hem uses only what is declared at the top.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.config

Singleton {
    id: root

    // the name of the monitor in use, such as "eDP-1", or ""
    readonly property string activeMonitor: Hyprland.focusedMonitor?.name ?? ""

    // the keyboard language, as the compositor calls it
    property string language: ""
    signal languageSwitched()

    // the title of the window in use, or ""
    readonly property string windowTitle: Hyprland.activeToplevel?.title ?? ""

    // What each monitor shows, by its name: { layout, tags }, and each tag
    // is { number, selected, occupied, urgent, elsewhere }. Tags are the
    // workspaces when the compositor has no tags; layout may be "".
    readonly property var desks: _desks ?? _workspaces()

    // Warmer colours for the evening, from hyprsunset. It doesn't tell when it
    // changes, so ask before showing it.
    property bool hasNightLight: false
    property bool nightLight: false

    function readNightLight() {
        sunset.running = true;
    }

    function setNightLight(on) {
        nightLight = on;
        Quickshell.execDetached(["hyprctl", "hyprsunset",
            ...(on ? ["temperature", String(Config.controls.night_light.temperature)] : ["identity"])]);
    }

    // a key bind sent hem a command, such as "volume up"
    signal command(line: string)

    // true if a window fills the whole monitor; a maximized one doesn't
    function isFullscreen(monitor) {
        const workspace = Hyprland.monitors.values.find(m => m.name === monitor)?.activeWorkspace;
        return Hyprland.toplevels.values.some(w =>
            w.workspace === workspace && (w.lastIpcObject.fullscreen ?? 0) >= 2);
    }

    // Runs a shell command outside of hem, so it goes on when hem ends with
    // the session.
    function run(command) {
        Hyprland.dispatch(`hl.dsp.exec_cmd(${JSON.stringify(command)})`);
    }

    // goes to a window of a program, known by any of these names
    function focusApp(names) {
        const short = name => name.toLowerCase().split(".").pop();
        const window = Hyprland.toplevels.values.find(w => {
            const app = w.wayland?.appId ?? w.lastIpcObject.class ?? "";
            return app !== "" && names.some(n => n.toLowerCase() === app.toLowerCase() || short(n) === short(app));
        });
        if (window)
            Hyprland.dispatch(_focus(window.address));
    }

    // The windows that belong to a monitor, in the order they are on it: { address,
    // title, app, tag, x, y, width, height, floating, recent, urgent, picture }.
    // The place is in parts of the monitor, recent is 0 for the last one used, and
    // picture is for a ScreencopyView.
    function windowsOn(monitor) {
        const desk = Hyprland.monitors.values.find(m => m.name === monitor);
        const slot = _slotOf(desk?.activeWorkspace);
        return Hyprland.toplevels.values.filter(w => w.lastIpcObject.at && w.workspace?.id > 0 && _slotOf(w.workspace) === slot)
            .map(w => {
                const at = w.lastIpcObject;
                const on = w.monitor ?? desk;
                const turned = (on.lastIpcObject.transform ?? 0) % 2 === 1;
                const width = (turned ? on.height : on.width) / on.scale;
                const height = (turned ? on.width : on.height) / on.scale;
                return {
                    address: w.address,
                    title: w.title,
                    app: w.wayland?.appId || at.class,
                    tag: w.workspace.id - slot * 10,
                    x: (at.at[0] - on.x) / width,
                    y: (at.at[1] - on.y) / height,
                    width: Math.max(1, at.size[0]) / width,
                    height: Math.max(1, at.size[1]) / height,
                    floating: at.floating,
                    recent: at.focusHistoryID,
                    urgent: w.urgent,
                    picture: w.wayland
                };
            })
            .sort((a, b) => a.x - b.x || a.y - b.y || (a.address < b.address ? -1 : 1));
    }

    // asks where they are, which windowsOn then tells
    function readWindows() {
        Hyprland.refreshToplevels();
    }

    // goes to the tag, and to that window unless it is ""
    function showWindow(monitor, tag, address) {
        if (!desks[monitor]?.tags.find(t => t.number === tag)?.selected)
            showTag(monitor, tag, address);
        else if (address)
            Hyprland.dispatch(_focus(address));
        else
            Hyprland.dispatch(`hl.dsp.focus({ monitor = "${monitor}" })`);
    }

    function moveWindow(monitor, address, tag) {
        const slot = _slotOf(Hyprland.monitors.values.find(m => m.name === monitor)?.activeWorkspace);
        Hyprland.dispatch(`hl.dsp.window.move({ workspace = "${slot * 10 + tag}", window = "address:0x${address}", follow = false })`);
    }

    function closeWindow(address) {
        Hyprland.dispatch(`hl.dsp.window.close({ window = "address:0x${address}" })`);
    }

    function showTag(monitor, number, address = "") {
        if (_desks)
            _eval(`Desk.view("${monitor}", ${number})` + (address ? `; hl.dispatch(${_focus(address)})` : ""));
        else if (address)
            Hyprland.dispatch(_focus(address));
        else
            Hyprland.dispatch(`hl.dsp.focus({ workspace = "${number}" })`);
    }

    // shows it along with the others, or no longer
    function toggleTag(monitor, number) {
        if (_desks)
            _eval(`Desk.toggle("${monitor}", ${number})`);
        else
            showTag(monitor, number);
    }

    function nextLayout(monitor) {
        _eval(`Desk.cycle_layout("${monitor}")`);
    }

    // one window at a time, or back
    function toggleFullLayout(monitor) {
        _eval(`Desk.monocle("${monitor}")`);
    }

    // How windows with that namespace come and go: "fade", "grow", or the edge
    // they slide from. The compositor moves them, in step with the monitor.
    function animate(namespace, entrance) {
        _entrances[namespace] = entrance;
        rules.restart();
    }

    // ---- Hyprland

    function _focus(address) {
        return `hl.dsp.focus({ window = "address:0x${address}" })`;
    }

    // With docs/desk.lua, workspace 23 can be tag 3 of the second monitor.
    function _slotOf(workspace) {
        return _desks && workspace?.id > 10 ? Math.floor(workspace.id / 10) : 0;
    }

    property var _entrances: ({})

    // reading its config again makes Hyprland forget them
    Timer {
        id: rules
        interval: 0
        onTriggered: {
            const lua = Object.entries(root._entrances).map(([namespace, entrance]) => {
                const style = { fade: "fade", grow: "popin 0%" }[entrance] ?? `slide ${entrance}`;
                return `hl.layer_rule({ name = "${namespace}", match = { namespace = "^${namespace}$" }, `
                    + `animation = "${style}", ignore_alpha = 0.01 })`;
            });
            root._eval(lua.join("; "));
        }
    }

    Process {
        id: sunset
        command: ["sh", "-c", "hyprctl hyprsunset identity get && hyprctl hyprsunset temperature"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [off, temperature] = text.trim().split("\n");
                root.hasNightLight = parseInt(temperature) > 0;
                root.nightLight = root.hasNightLight && off !== "true" && parseInt(temperature) < 6000;
            }
        }
    }

    function _eval(lua) {
        Quickshell.execDetached(["hyprctl", "eval", lua]);
    }

    // desk.lua (docs/desk.lua) tells what each monitor shows; without it, go by
    // Hyprland's workspaces.
    property var _desks: null

    function _readDesks(json) {
        let state;
        try {
            state = JSON.parse(json);
        } catch (e) {
            return;
        }
        const desks = {};
        for (const m of state.monitors)
            desks[m.name] = {
                layout: m.layout,
                tags: [1, 2, 3, 4, 5, 6, 7, 8, 9].map(n => ({
                    number: n,
                    selected: m.selected.includes(n),
                    occupied: m.occupied.includes(n),
                    urgent: m.urgent.includes(n),
                    elsewhere: m.visible.includes(n)
                }))
            };
        _desks = desks;
    }

    function _workspaces() {
        const all = Hyprland.workspaces.values.filter(w => w.id > 0);
        const last = Math.max(5, ...all.map(w => w.id));
        const desks = {};
        for (const monitor of Hyprland.monitors.values)
            desks[monitor.name] = {
                layout: "",
                tags: Array.from({ length: last }, (_, i) => {
                    const workspace = all.find(w => w.id === i + 1);
                    return {
                        number: i + 1,
                        selected: (workspace?.active ?? false) && workspace.monitor === monitor,
                        occupied: (workspace?.toplevels.values.length ?? 0) > 0,
                        urgent: workspace?.urgent ?? false,
                        elsewhere: (workspace?.active ?? false) && workspace.monitor !== monitor
                    };
                })
            };
        return desks;
    }

    // It only tells about changes, so ask once.
    Socket {
        id: desk
        path: Hyprland.requestSocketPath
        connected: true
        onConnectedChanged: {
            if (connected) {
                write("repl Desk.state()");
                flush();
            }
        }
        // the answer can come in parts
        property string answer: ""
        parser: SplitParser {
            splitMarker: ""
            onRead: part => {
                desk.answer += part;
                root._readDesks(desk.answer);
            }
        }
    }

    // Hyprland also reports a keyboard that was just plugged in or whose
    // settings were read again, so remember what each one had.
    property var _keyboards: ({})

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "custom" && event.data.startsWith("hem "))
                root.command(event.data.slice(4));
            else if (event.name === "custom" && event.data.startsWith("desk>>"))
                root._readDesks(event.data.slice(6));
            else if (event.name === "activelayout")
                root._layout(...event.parse(2));
            else if (["fullscreen", "openwindow", "closewindow", "movewindowv2", "changefloatingmode"].includes(event.name))
                windows.restart();
            else if (event.name === "configreloaded")
                rules.restart();
        }
    }

    function _layout(keyboard, layout) {
        const before = _keyboards[keyboard];
        _keyboards[keyboard] = layout;
        if (before === undefined || before === layout)
            return;
        language = layout;
        languageSwitched();
    }

    // these events don't say where the windows are now
    Timer {
        id: windows
        interval: 50
        onTriggered: Hyprland.refreshToplevels()
    }

    Process {
        running: true
        command: ["hyprctl", "-j", "devices"]
        stdout: StdioCollector {
            onStreamFinished: {
                let keyboards = [];
                try {
                    keyboards = JSON.parse(text).keyboards;
                } catch (e) {
                    console.warn(`can't read the keyboards from hyprctl: ${e}`);
                }
                for (const k of keyboards) {
                    root._keyboards[k.name] = root._keyboards[k.name] ?? k.active_keymap;
                    if (k.main)
                        root.language = root._keyboards[k.name];
                }
            }
        }
    }
}

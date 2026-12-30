// SPDX-License-Identifier: GPL-3.0-or-later
// Everything hem asks of Hyprland. PluginCompositor.qml tells what each of these is.

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.config
import qs.plugins

PluginCompositor {
    id: root

    activeMonitor: Hyprland.focusedMonitor?.name ?? ""
    windowTitle: Hyprland.activeToplevel?.title ?? ""
    desks: _desks ?? _workspaces()

    function nextLanguage() {
        Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"]);
    }

    // hyprsunset doesn't tell when it changes
    function readNightLight() {
        sunset.running = true;
    }

    function setNightLight(on) {
        trial.stop();
        nightLight = on;
        _warm(on);
    }
    function _warm(on) {
        Quickshell.execDetached(["hyprctl", "hyprsunset", ...(on ? ["temperature", String(_temperature)] : ["identity"])]);
    }

    // A new temperature shows at once; while the night light is off only for a
    // moment, to see what it is like.
    readonly property int _temperature: Config.controls.night_light.temperature
    property bool _ready: false
    property bool _tries: false
    Component.onCompleted: _ready = true
    on_TemperatureChanged: {
        if (trial.running) {
            _try();
        } else if (_ready && Config.controlsStarted) {
            _tries = true;
            sunset.running = true;
        }
    }
    function _try() {
        _warm(true);
        trial.restart();
    }
    Timer {
        id: trial
        interval: 2500
        onTriggered: if (!root.nightLight) root._warm(false)
    }

    function isFullscreen(monitor) {
        const workspace = Hyprland.monitors.values.find(m => m.name === monitor)?.activeWorkspace;
        return Hyprland.toplevels.values.some(w =>
            w.workspace === workspace && (w.lastIpcObject.fullscreen ?? 0) >= 2);
    }

    function run(command) {
        Hyprland.dispatch(`hl.dsp.exec_cmd(${JSON.stringify(command)})`);
    }

    function focusApp(names) {
        const window = Hyprland.toplevels.values.find(w => isApp(w.wayland?.appId ?? w.lastIpcObject.class ?? "", names));
        if (window)
            Hyprland.dispatch(_focus(window.address));
    }

    function windowsOn(monitor) {
        const desk = Hyprland.monitors.values.find(m => m.name === monitor);
        const slot = _slotOf(desk?.activeWorkspace);
        return Hyprland.toplevels.values.filter(w => w.lastIpcObject.at && (_scratchpadOf(w) < 0 ? w.monitor === desk
            : w.workspace?.id > 0 && _slotOf(w.workspace) === slot))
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
                    tag: _scratchpadOf(w) || w.workspace.id - slot * 10,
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

    // by name, as Hyprland gives them no numbers
    readonly property var _scratchpads: [...new Set(Hyprland.toplevels.values.map(w => w.workspace?.name ?? "")
        .filter(name => name.startsWith("special:")))].sort()
    function _scratchpadOf(window) {
        const at = _scratchpads.indexOf(window.workspace?.name);
        return at < 0 ? 0 : -1 - at;
    }

    function scratchpadsOn(monitor) {
        const desk = Hyprland.monitors.values.find(m => m.name === monitor);
        return _scratchpads.map((name, i) => {
            const windows = Hyprland.toplevels.values.filter(w => w.workspace?.name === name && w.monitor === desk);
            return {
                number: -1 - i,
                name: name.slice("special:".length),
                selected: desk?.lastIpcObject.specialWorkspace?.name === name,
                occupied: windows.length > 0,
                urgent: windows.some(w => w.urgent),
                elsewhere: false
            };
        }).filter(s => s.occupied);
    }

    function readWindows() {
        Hyprland.refreshToplevels();
        Hyprland.refreshMonitors();
    }

    function showWindow(monitor, tag, address) {
        const toMonitor = `hl.dispatch(hl.dsp.focus({ monitor = "${monitor}" }))`;
        if (tag < 0) {
            // it opens where the keyboard is, when one of its windows gets it
            const last = windowsOn(monitor).filter(w => w.tag === tag).sort((a, b) => a.recent - b.recent)[0];
            _eval(`${toMonitor}; hl.dispatch(${_focus(address || last?.address)})`);
            return;
        }
        // it would stay above an empty tag
        if (!address && scratchpadsOn(monitor).some(s => s.selected))
            _eval(`${toMonitor}; local open = hl.get_active_monitor().active_special_workspace; `
                + `if open then hl.dispatch(hl.dsp.workspace.toggle_special(open.name:sub(9))) end`);
        if (!desks[monitor]?.tags.find(t => t.number === tag)?.selected)
            showTag(monitor, tag, address);
        else if (address)
            Hyprland.dispatch(_focus(address));
        else
            Hyprland.dispatch(`hl.dsp.focus({ monitor = "${monitor}" })`);
    }

    function moveWindow(monitor, address, tag) {
        const slot = _slotOf(Hyprland.monitors.values.find(m => m.name === monitor)?.activeWorkspace);
        const workspace = tag < 0 ? _scratchpads[-1 - tag] : slot * 10 + tag;
        Hyprland.dispatch(`hl.dsp.window.move({ workspace = "${workspace}", window = "address:0x${address}", follow = false })`);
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

    function toggleTag(monitor, number) {
        if (_desks)
            _eval(`Desk.toggle("${monitor}", ${number})`);
        else
            showTag(monitor, number);
    }

    layouts: ["master", "dwindle", "scrolling", "monocle"]

    // desk.lua has to hear of it, as Hyprland doesn't tell
    function setLayout(monitor, name) {
        _eval(`for _, m in ipairs(hl.get_monitors()) do local ws = m.active_workspace; if m.name == "${monitor}" and ws then `
            + `hl.workspace_rule({ workspace = tostring(ws.id), layout = "${name}" }); `
            + `for _, lib in pairs(package.loaded) do if type(lib) == "table" and rawget(lib, "layout_hint") then lib.layout_hint(ws.id, "${name}") end end `
            + `end end`);
    }

    function nextLayout(monitor) {
        _eval(`Desk.cycle_layout("${monitor}")`);
    }

    function toggleFullLayout(monitor) {
        _eval(`Desk.monocle("${monitor}")`);
    }

    function animate(namespace, entrance) {
        _entrances[namespace] = entrance;
        rules.restart();
    }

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
                if (trial.running)
                    return;
                const [off, temperature] = text.trim().split("\n");
                root.hasNightLight = parseInt(temperature) > 0;
                root.nightLight = root.hasNightLight && off !== "true" && parseInt(temperature) < 6000;
                if (root._tries && root.hasNightLight)
                    root._try();
                root._tries = false;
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

    // programs that type for you, like wtype, bring a keyboard of their own
    function _isVirtual(keyboard) {
        return keyboard.startsWith("hl-virtual-keyboard");
    }
    function _layout(keyboard, layout) {
        if (_isVirtual(keyboard))
            return;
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
                for (const k of keyboards.filter(k => !root._isVirtual(k.name))) {
                    root._keyboards[k.name] = root._keyboards[k.name] ?? k.active_keymap;
                    if (k.main)
                        root.language = root._keyboards[k.name];
                }
            }
        }
    }
}

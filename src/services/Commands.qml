// SPDX-License-Identifier: GPL-3.0-or-later
// Commands, from `hem ...` in a terminal or from a key bind through
// the compositor, which starts no program and so is faster.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.SystemTray
import qs.config
import qs.plugins

Singleton {
    id: root

    signal popup(content: var)
    signal panel(name: string, monitor: string)
    property string openPanel: ""
    property bool inIsland: false           // that is where it is
    // each with the items of the bar that it belongs to
    readonly property var panels: Object.assign({
        calendar: ["clock"],
        layout: ["layout"],
        sound: ["volume"],
        quick: ["battery", "network", "bluetooth"],
        media: ["media"],
        notifications: ["notifications"]
    }, Plugins.panels)

    readonly property QtObject bar: QtObject {
        property bool on: true
        function set(to) { on = to; }

        readonly property bool island: ["island", "notch"].includes(Config.bar.style)
        readonly property var screens: !Config.bar.enabled ? [] : Quickshell.screens.filter(s =>
            Config.bar.monitor === "all" || Monitors.matches(s, Config.bar.monitor))
        // true if panels can open from it on that monitor
        function isOn(monitor) {
            return on && screens.some(s => s.name === monitor);
        }
    }

    // Each gets the words after its name and returns an error, nothing, or
    // { answer } to print.
    readonly property var commands: Object.assign({
        volume: words => root._level(Audio.output, Config.controls.volume, words),
        microphone: words => root._level(Audio.input, Config.controls.microphone, words),
        output: words => root._device(Audio.outputs, Audio.output.node, words),
        input: words => root._device(Audio.inputs, Audio.input.node, words),
        brightness: words => root._brightness(words),
        profile: words => root._profile(words),
        language: words => words[0] === "next" ? Compositor.nextLanguage() : "use next",
        locks: () => Locks.refresh(),
        dnd: words => root._switch(DoNotDisturb, words),
        caffeine: words => root._switch(Caffeine, words),
        silence: words => root._switch(Silence, words),
        bar: words => root._switch(root.bar, words),
        panel: words => root._panel(words),
        tag: words => root._tag(words),
        layout: words => root._layout(words),
        media: words => root._media(words[0]),
        tray: () => ({ answer: SystemTray.items.values.map(p => [p.id, p.title].join("\t")).join("\n") }),
        refresh: words => CustomItems.refresh((words[0] ?? "").replace("custom.", "")) ? ""
            : `use one of your own items: ${Config.customItems.join(", ") || "there are none"}`,
        notifications: words => root._notifications(words[0]),
        popup: words => root._popup(words),
        check: () => [...Config.problems, ...Plugins.worries, Compositor.problem].filter(p => p).join("\n")
    }, Plugins.commands)

    // What Tab can add after a command besides the words in bin/hem. Each gets the
    // words before it and returns names, or [name, description].
    readonly property var completions: Object.assign({
        output: words => root._deviceNames(Audio.outputs, words),
        input: words => root._deviceNames(Audio.inputs, words),
        brightness: words => words.length === 1 ? root._monitorNames() : [],
        profile: words => words.length === 0 ? Power.profiles : [],
        panel: words => [Object.keys(panels), root._monitorNames()][words.length] ?? [],
        tag: words => [(Compositor.desks[Monitors.active]?.tags ?? []).map(t => String(t.number)),
            root._monitorNames()][words.length] ?? [],
        layout: words => [Compositor.layouts, root._monitorNames()][words.length] ?? [],
        refresh: words => words.length === 0 ? Config.customItems.map(name => name.replace("custom.", "")) : []
    }, Plugins.completions)

    function complete(line) {
        const words = line.split(/\s+/).filter(w => w);
        const name = words.shift();
        const found = name === undefined ? Object.keys(commands) : name in completions ? completions[name](words) : [];
        return Array.from(found, name => [].concat(name).join("\t")).join("\n");
    }
    function _deviceNames(all, words) {
        return words.length > 0 ? [] : all.filter(n => !SoundList.hidden(n)).map(n => [SoundList.name(n), n.name]);
    }
    function _monitorNames() {
        return Quickshell.screens.map(s => [s.name, Monitors.nameOf(s.name)]);
    }

    // returns { error } or { answer }
    function run(line) {
        const words = line.trim().split(/\s+/);
        const name = words.shift();
        if (!(name in commands))
            return { error: `unknown command "${name}"; there are ${Object.keys(commands).join(", ")}` };
        const result = commands[name](words) ?? "";
        return typeof result === "string" ? { error: result } : result;
    }

    // runs what is written for a click in a settings file
    function act(command, monitor) {
        const line = command.replace(/\{monitor\}/g, monitor);
        if (line.startsWith("hem "))
            run(line.slice(4));
        else if (line !== "")
            Compositor.run(line);
    }

    function _percent(word) {
        return /^\d+%?$/.test(word ?? "") ? Math.min(150, parseInt(word)) : -1;
    }

    function _switch(service, words) {
        const what = words[0];
        if (what === "status")
            return { answer: service.on ? "on" : "off" };
        if (!["on", "off", "toggle"].includes(what))
            return "use on, off, toggle or status";
        service.set(what === "toggle" ? !service.on : what === "on");
    }

    function _level(device, options, words) {
        const what = words[0];
        if (!device.audio)
            return "no audio device";
        if (what === "up" || what === "down")
            device.step(what === "up" ? options.step : -options.step);
        else if (what === "mute")
            device.toggleMute();
        else if (_percent(what) >= 0)
            device.set(Math.min(_percent(what), device.max));
        else
            return "use up, down, mute or a percent";
    }

    function _device(all, used, words) {
        const what = words.join(" ");
        const shown = all.filter(n => n === used || !SoundList.hidden(n));
        const line = n => `${n === used ? "*" : shown.includes(n) ? " " : "-"} ${SoundList.name(n)}\t${n.name}`;
        if (what === "list")
            return { answer: all.map(line).join("\n") };
        const to = what === "next" || what === "previous"
            ? shown[(shown.indexOf(used) + (what === "next" ? 1 : -1) + shown.length) % shown.length]
            : all.find(n => [n.name, SoundList.name(n)].some(name => name.toLowerCase() === what.toLowerCase()));
        if (!to)
            return "use next, previous, list or a name from the list";
        Audio.use(to);
    }

    function _brightness(words) {
        const what = words[0];
        const monitor = words[1] ?? Monitors.active;
        const step = Config.controls.brightness.step;
        if (what === "up" || what === "down")
            Brightness.step(monitor, what === "up" ? step : -step);
        else if (_percent(what) >= 0)
            Brightness.set(monitor, Math.min(100, _percent(what)));
        else
            return "use up, down or a percent, then a monitor if it isn't the active one";
    }

    function _profile(words) {
        const what = words.join(" ");
        const all = Power.profiles;
        const at = all.indexOf(Power.wanted || Power.profile);
        if (all.length === 0)
            return "no power profiles";
        if (what === "list")
            return { answer: all.map(name => `${name === Power.profile ? "*" : " "} ${name}`).join("\n") };
        const to = what === "next" ? all[(at + 1) % all.length]
            : what === "previous" ? all[(Math.max(at, 0) - 1 + all.length) % all.length]
            : all.find(name => [name, Power.profileName(name)].some(n => n.toLowerCase() === what.toLowerCase()));
        if (!to)
            return "use next, previous, list or a name from the list";
        Power.askProfile(to);
    }

    function _panel(words) {
        if (!(words[0] in panels))
            return `use ${Object.keys(panels).join(", ")}, then a monitor if it isn't the active one`;
        panel(words[0], words[1] ?? Monitors.active);
    }

    function _tag(words) {
        const what = words[0];
        const monitor = words[1] ?? Monitors.active;
        const tags = Compositor.desks[monitor]?.tags ?? [];
        if (tags.some(t => t.number === Number(what))) {
            Compositor.showTag(monitor, Number(what));
        } else if (what === "next" || what === "previous") {
            const shown = tags.filter(t => Config.bar.tags.show_empty || t.selected || t.occupied);
            const at = shown.findIndex(t => t.selected) + (what === "next" ? 1 : -1);
            if (shown.length > 1)
                Compositor.showTag(monitor, shown[(at + shown.length) % shown.length].number);
        } else {
            return "use next, previous or a number, then a monitor if it isn't the active one";
        }
    }

    function _layout(words) {
        const monitor = words[1] ?? Monitors.active;
        if (words[0] === "next")
            Compositor.nextLayout(monitor);
        else if (words[0] === "full")
            Compositor.toggleFullLayout(monitor);
        else if (Compositor.layouts.includes(words[0]))
            Compositor.setLayout(monitor, words[0]);
        else
            return `use ${["next", "full", ...Compositor.layouts].join(", ")}, then a monitor if it isn't the active one`;
    }

    function _media(what) {
        const player = Media.player;
        if (!["play", "next", "previous"].includes(what))
            return "use play, which also pauses, next or previous";
        if (!player)
            return "nothing plays";
        if (what === "play" && player.canTogglePlaying)
            player.togglePlaying();
        else if (what === "next" && player.canGoNext)
            player.next();
        else if (what === "previous" && player.canGoPrevious)
            player.previous();
    }

    function _notifications(what) {
        if (what === "clear")
            Notifications.clear();
        else if (what === "close")
            Notifications.showing.forEach(e => Notifications.putAway(e));
        else if (what === "list")
            return { answer: Notifications.entries.map(e => [e.app, e.title, e.body].join("\t")).join("\n") };
        else
            return "use clear, close or list";
    }

    // popup [icon=NAME] [value=PERCENT] [TEXT...]
    function _popup(words) {
        const content = { icon: "info", value: -1 };
        while (words.length && /^(icon|value)=./.test(words[0])) {
            const [key, value] = words.shift().split("=");
            content[key] = key === "value" ? _percent(value) : value;
            if (key === "value" && content.value < 0)
                return "value has to be a percent";
        }
        content.text = words.join(" ");
        if (content.text === "" && content.value < 0)
            return "use popup [icon=NAME] [value=PERCENT] [TEXT]";
        popup(content);
    }

    IpcHandler {
        target: "hem"
        function run(line: string): string {
            const result = root.run(line);
            return result.error ? "error: " + result.error : result.answer ?? "";
        }
        function complete(line: string): string {
            return root.complete(line);
        }
    }

    Connections {
        target: Compositor
        function onCommand(line) {
            const error = root.run(line).error;
            if (error)
                console.warn(`"${line}": ${error}`);
        }
    }
}

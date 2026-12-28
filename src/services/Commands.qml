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
    signal power(what: string)
    signal launcher(section: string)
    signal overview()
    signal menu(folder: string, prompt: string)
    signal panel(name: string, monitor: string)
    property string openPanel: ""
    // each with the items of the bar that it belongs to
    readonly property var panels: Object.assign({
        calendar: ["clock"],
        timers: ["timer", "clock"],
        sound: ["volume"],
        quick: ["battery", "network", "bluetooth"],
        media: ["media"],
        privacy: ["privacy", "volume"],
        updates: ["updates"],
        notifications: ["notifications"],
        launcher: []
    }, Plugins.panels)

    readonly property QtObject bar: QtObject {
        property bool on: true
        function set(to) { on = to; }
    }

    // Each gets the words after its name and returns an error, nothing, or
    // { answer } to print.
    readonly property var commands: Object.assign({
        volume: words => root._level(Audio.output, Config.controls.volume, words),
        microphone: words => root._level(Audio.input, Config.controls.microphone, words),
        output: words => root._device(Audio.outputs, Audio.output.node, words),
        input: words => root._device(Audio.inputs, Audio.input.node, words),
        brightness: words => root._brightness(words),
        locks: () => Locks.refresh(),
        dnd: words => root._switch(DoNotDisturb, words),
        caffeine: words => root._switch(Caffeine, words),
        silence: words => root._switch(Silence, words),
        bar: words => root._switch(root.bar, words),
        panel: words => root._panel(words),
        launcher: words => root._launcher(words[0]),
        overview: () => root.overview(),
        tag: words => root._tag(words),
        layout: words => root._layout(words),
        media: words => root._media(words[0]),
        tray: () => ({ answer: SystemTray.items.values.map(p => [p.id, p.title].join("\t")).join("\n") }),
        updates: words => root._updates(words[0]),
        timer: words => root._timer(words),
        refresh: words => CustomItems.refresh((words[0] ?? "").replace("custom.", "")) ? ""
            : `use one of your own items on the bar: ${Config.customItems.join(", ") || "there are none"}`,
        notifications: words => root._notifications(words[0]),
        power: words => root._power(words[0] ?? "toggle"),
        popup: words => root._popup(words),
        check: () => [...Config.problems, PasswordAgent.problem].filter(p => p).join("\n")
    }, Plugins.commands)

    // returns { error } or { answer }
    function run(line) {
        const words = line.trim().split(/\s+/);
        const name = words.shift();
        if (!(name in commands))
            return { error: `unknown command "${name}"; there are ${Object.keys(commands).join(", ")}` };
        const result = commands[name](words) ?? "";
        return typeof result === "string" ? { error: result } : result;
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

    function _panel(words) {
        if (!(words[0] in panels))
            return `use ${Object.keys(panels).join(", ")}, then a monitor if it isn't the active one`;
        panel(words[0], words[1] ?? Monitors.active);
    }

    function _launcher(section = Config.launcher.sections[0]) {
        const sections = Array.from(Config.launcher.sections);
        if (!sections.includes(section))
            return `use ${sections.join(", ")}; launcher.toml has the sections`;
        launcher(section);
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
        else
            return "use next, or full for one window at a time, then a monitor if it isn't the active one";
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

    function _updates(what) {
        if (what === "check")
            Updates.check();
        else if (what === "install")
            Updates.install();
        else if (what === "list")
            return { answer: Updates.packages.map(p => `${p.name} ${p.from} -> ${p.to}`).join("\n") };
        else
            return "use check, install or list";
    }

    function _timer(words) {
        const what = words[0];
        const name = words.slice(1).join(" ").toLowerCase();
        const entry = name ? Timers.entries.find(e => Timers.title(e).toLowerCase() === name) : Timers.next;
        if (what === "list")
            return { answer: Timers.entries.map(e => [Timers.clock(e.remaining), Timers.title(e),
                e.ringing ? "ringing" : e.paused ? "paused" : ""].join("\t").trim()).join("\n") };
        if (what === "stop" || what === "snooze") {
            Timers.ringing.forEach(e => what === "stop" ? Timers.remove(e) : Timers.snooze(e));
            return;
        }
        if (what === "pause" || what === "cancel") {
            if (!entry)
                return name ? "no timer has that name" : "there is no timer";
            what === "cancel" ? Timers.remove(entry) : Timers.pause(entry, !entry.paused);
            return;
        }
        const timer = Timers.parse(words.join(" "), true);
        if (!timer)
            return "use a time such as 10m, 1h30m or 14:30 and maybe a name, or list, pause, cancel, stop or snooze";
        startTimer(timer);
    }

    function startTimer(timer) {
        Timers.start(timer);
        popup({ icon: "timer", value: -1, text: [timer.name, Timers.goal(timer)].filter(t => t).join(" · ") });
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

    function _power(what) {
        const buttons = Object.keys(Config.power.commands);
        if (!["open", "close", "toggle", ...buttons].includes(what))
            return `use open, close, toggle, or ${buttons.join(", ")} to do it right away`;
        power(what);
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
        // for bin/hem, which has put the lines in that folder
        function menu(folder: string, prompt: string): void {
            root.menu(folder, prompt);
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

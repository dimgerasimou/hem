// SPDX-License-Identifier: GPL-3.0-or-later
// Commands, from `hem ...` in a terminal or from a key bind through
// the compositor, which starts no program and so is faster.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

Singleton {
    id: root

    signal popup(content: var)

    // Each gets the words after its name and returns an error, nothing, or
    // { answer } to print.
    readonly property var commands: ({
        volume: words => root._level(Audio.output, Config.controls.volume, words),
        microphone: words => root._level(Audio.input, Config.controls.microphone, words),
        brightness: words => root._brightness(words),
        locks: () => Locks.refresh(),
        dnd: words => root._switch(words, DoNotDisturb.on, to => DoNotDisturb.set(to === "toggle" ? !DoNotDisturb.on : to === "on")),
        caffeine: words => root._switch(words, Caffeine.on, to => Caffeine.set(to === "toggle" ? !Caffeine.on : to === "on")),
        silence: words => root._switch(words, Silence.on, to => Silence.set(to === "toggle" ? !Silence.on : to === "on")),
        popup: words => root._popup(words),
        check: () => Config.problems.join("\n")
    })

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

    function _switch(words, on, set) {
        const what = words[0];
        if (what === "status")
            return { answer: on ? "on" : "off" };
        if (what !== "on" && what !== "off" && what !== "toggle")
            return "use on, off, toggle or status";
        set(what);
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

// SPDX-License-Identifier: GPL-3.0-or-later
// Brightness of any monitor, through the command in controls.toml.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

Singleton {
    id: root

    signal changed(monitor: string, percent: int)
    signal failed(monitor: string)

    // What is still to do for each monitor: { step } or { set }. External
    // monitors take a while to answer, so the steps of a held key add up
    // here and go out together.
    property var _todo: ({})

    function step(monitor, by) {
        const now = _todo[monitor] ?? { step: 0 };
        _todo[monitor] = "set" in now ? { set: Math.max(0, Math.min(100, now.set + by)) } : { step: now.step + by };
        _next();
    }

    function set(monitor, to) {
        _todo[monitor] = { set: to };
        _next();
    }

    function _next() {
        const monitor = Object.keys(_todo)[0];
        if (process.running || monitor === undefined)
            return;
        const job = _todo[monitor];
        delete _todo[monitor];
        if (job.step === 0) {
            _next();
            return;
        }
        const fill = {
            action: "set" in job ? "set" : job.step > 0 ? "up" : "down",
            amount: Math.min(100, Math.abs(job.set ?? job.step)),
            monitor: monitor
        };
        process.monitor = monitor;
        process.command = Config.controls.brightness.command.split(/\s+/).filter(w => w !== "")
            .map(word => word.replace(/\{(\w+)\}/g, (all, key) => fill[key] ?? all));
        process.running = true;
    }

    Process {
        id: process
        property string monitor
        property bool answered
        stdout: StdioCollector { id: output }
        onStarted: answered = true
        onExited: code => {
            const percent = parseInt(output.text);
            if (code === 0 && !isNaN(percent))
                root.changed(monitor, percent);
            else
                root.failed(monitor);
        }
        onRunningChanged: {
            if (running) {
                answered = false;
                return;
            }
            if (!answered)      // no such command
                root.failed(monitor);
            Qt.callLater(root._next);
        }
    }
}

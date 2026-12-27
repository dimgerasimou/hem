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

    // percent, by monitor, of those that were read or changed
    property var levels: ({})

    // What is still to do for each monitor: { step }, { set } or { read }. External
    // monitors take a while to answer, so the steps of a held key add up
    // here and go out together.
    property var _todo: ({})

    // finds out without changing it
    function read(monitor) {
        _todo[monitor] = _todo[monitor] ?? { read: true };
        _next();
    }

    function step(monitor, by) {
        const now = _todo[monitor]?.read ? { step: 0 } : _todo[monitor] ?? { step: 0 };
        _todo[monitor] = "set" in now ? { set: Math.max(0, Math.min(100, now.set + by)) } : { step: now.step + by };
        _next();
    }

    function set(monitor, to) {
        _todo[monitor] = { set: to };
        _learn(monitor, to);
        _next();
    }

    // New ones wait for the last answer, so they all show up at once.
    property var _read: ({})
    function _learn(monitor, percent) {
        _read[monitor] = percent;
        if (monitor in levels)
            levels = Object.assign({}, _read);
    }

    function _next() {
        const monitor = Object.keys(_todo)[0];
        if (process.running)
            return;
        if (monitor === undefined) {
            levels = Object.assign({}, _read);
            return;
        }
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
        process.reads = job.read ?? false;
        process.command = Config.controls.brightness[process.reads ? "read" : "command"].split(/\s+/).filter(w => w !== "")
            .map(word => word.replace(/\{(\w+)\}/g, (all, key) => fill[key] ?? all));
        process.running = true;
    }

    Process {
        id: process
        property string monitor
        property bool reads
        property bool answered
        stdout: StdioCollector { id: output }
        onStarted: answered = true
        onExited: code => {
            const percent = parseInt(output.text);
            const known = code === 0 && !isNaN(percent);
            if (known && !root._todo[monitor])
                root._learn(monitor, percent);
            if (!reads && known)
                root.changed(monitor, percent);
            else if (!reads)
                root.failed(monitor);
        }
        onRunningChanged: {
            if (running) {
                answered = false;
                return;
            }
            if (!answered && !reads)    // no such command
                root.failed(monitor);
            Qt.callLater(root._next);
        }
    }
}

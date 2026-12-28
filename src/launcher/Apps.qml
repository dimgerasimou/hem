// SPDX-License-Identifier: GPL-3.0-or-later
// The programs, the user's own commands and the power buttons.
pragma Singleton

import QtQuick
import Quickshell
import qs.config
import qs.power
import qs.services
import "search.js" as Search

Singleton {
    readonly property string icon: "search"
    readonly property string hint: "Search apps"
    readonly property string layout: Config.launcher.style

    // hem's service would take them with it when it ends, so the compositor
    // starts them
    function _start(command, terminal, folder) {
        const line = Array.from(command).map(Search.quote).join(" ");
        Compositor.run((folder ? `cd ${Search.quote(folder)} && ` : "")
            + (terminal ? `${Config.launcher.terminal} ` : "") + line);
    }

    readonly property var _apps: Array.from(DesktopEntries.applications.values)
        .filter(app => !app.noDisplay && !Config.launcher.hide.some(pattern => Config.matches(pattern, app.name)))
    readonly property var _programs: _apps.map(app => ({
        key: `app:${app.id}`,
        title: app.name,
        note: app.genericName,
        also: [app.genericName, Array.from(app.keywords).join(" "), app.id].join(" "),
        app: app.icon,
        icon: "apps",
        run: () => _start(app.command, app.runInTerminal, app.workingDirectory)
    }))
    // what they can do besides opening, such as a private window
    readonly property var _actions: [].concat(..._apps.map(app => Array.from(app.actions).map(action => ({
        key: `app:${app.id}:${action.id}`,
        title: action.name,
        note: app.name,
        also: app.name,
        app: app.icon,
        icon: "apps",
        weight: -15,
        run: () => _start(action.command, app.runInTerminal, app.workingDirectory)
    }))))
    readonly property var _commands: Object.entries(Config.launcher.commands).map(([name, options]) => ({
        key: `command:${name}`,
        title: name,
        icon: options.icon,
        run: () => Compositor.run(options.command)
    }))
    readonly property var _power: !Config.launcher.power ? [] : Array.from(Config.power.buttons).map(name => ({
        key: `power:${name}`,
        title: PowerNames.all[name],
        icon: name,
        weight: -20,
        question: ["logout", "reboot", "shutdown"].includes(name) ? "Sure?" : "",
        run: () => Commands.power(name)
    }))

    function find(typed) {
        if (typed.trim() === "") {
            const by = (a, b) => Launch.weight(b.key) - Launch.weight(a.key)
                || a.title.toLowerCase().localeCompare(b.title.toLowerCase());
            return _programs.concat(_commands).sort(by);
        }
        const found = Search.best(_programs.concat(_commands, _actions, _power), typed, Launch.bonuses(), 100);
        const sum = Config.launcher.sections.includes("calculator") && Calculator.looksLikeOne(typed)
            ? Calculator.answer(typed) : null;
        const timer = Timers.parse(typed.replace(/^\s*timer\s+/i, ""), /^\s*timer\s/i.test(typed));
        const first = [timer ? { key: "", title: `Timer ${timer.at ? "until" : "for"} ${Timers.goal(timer)}`, note: timer.name, icon: "timer",
            run: () => Commands.startTimer(timer) } : null, sum];
        return [...first.filter(e => e), ...found];
    }
}

// SPDX-License-Identifier: GPL-3.0-or-later
// `hem settings`: a window to change everything in ~/.config/hem.

import Quickshell
import Quickshell.Io
import qs.config
import qs.plugins
import qs.services

Plugin {
    quick: ({ settings: { icon: "settings", title: "hem settings", description: "Opens this window.", run: () => open("") } })
    commands: ({ settings: words => open(words[0] ?? "") })
    completions: ({ settings: words => words.length > 0 ? []
        : [...Array.from(Config.files, f => f.name), "plugins",
            ...Object.keys(Plugins.options).filter(name => Object.keys(Plugins.options[name]).length > 0)] })

    function open(page) {
        if (window.running) {
            tell("open", page);
            Compositor.focusApp(["hem-settings"]);
            return;
        }
        window.page = page;
        window.running = true;
    }

    function tell(what, text) {
        Quickshell.execDetached(["quickshell", "ipc", "-p", window.program, "call", "settings", what, text]);
    }

    // only a plugin that runs knows what it has
    readonly property string pluginItems: JSON.stringify(Plugins.running.map(p => ({ plugin: p.name, items: p.plugin.items,
        quick: Object.entries(p.plugin.quick).map(([name, part]) => ({ name, title: part.title, icon: part.icon,
            description: part.description ?? "", kind: Plugins.quickKind(part) })),
        gives: ["profiles", "brightness"].filter(part => p.plugin[part] !== null) })))
    onPluginItemsChanged: if (window.running) tell("items", pluginItems)

    // a program of its own, so nothing of it stays after it closes
    Process {
        id: window
        readonly property string program: Quickshell.shellPath("program.qml")
        property string page
        command: ["quickshell", "-p", program]
        environment: ({
            HEM_PROGRAM: `${Plugins.folders.settings}/Settings.qml`,
            HEM_PAGE: page,
            HEM_ITEMS: pluginItems,
            QS_APP_ID: "hem-settings"
        })
        stderr: SplitParser { onRead: line => console.warn(line) }
    }
}

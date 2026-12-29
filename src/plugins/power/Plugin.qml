// SPDX-License-Identifier: GPL-3.0-or-later
// The power menu. The launcher finds its buttons too.

import qs.plugins

Plugin {
    quick: ({ power: { icon: "shutdown", title: "Power menu", description: "Opens the power menu.", run: () => menu.show() } })
    commands: ({ power: words => menu.command(words[0] ?? "toggle") })
    entries: !Plugins.options.power.in_launcher ? [] : Array.from(menu.buttons).map(name => ({
        key: `power:${name}`,
        title: menu.names[name],
        icon: name,
        weight: -20,
        question: ["logout", "reboot", "shutdown"].includes(name) ? "Sure?" : "",
        run: () => menu.run(name)
    }))

    PowerMenu { id: menu }
}

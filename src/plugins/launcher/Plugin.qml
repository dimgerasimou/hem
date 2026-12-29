// SPDX-License-Identifier: GPL-3.0-or-later
// The launcher, which scripts can also use as a menu.

import qs.plugins

Plugin {
    panels: ({ launcher: [] })
    commands: ({
        launcher: words => launcher.command(words[0]),
        // from bin/hem: the folder with the lines, then what it asks
        menu: words => (words[0] ?? "").startsWith("/") ? launcher.ask(words[0], words.slice(1).join(" "))
            : "give it lines to choose from, such as: ls | hem menu"
    })

    completions: ({ launcher: words => words.length === 0 ? Launch.sections : [] })

    Launcher { id: launcher }
}

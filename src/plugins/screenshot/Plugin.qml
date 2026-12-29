// SPDX-License-Identifier: GPL-3.0-or-later
// Screenshots of an area, a window or a monitor.

import Quickshell
import qs.plugins
import qs.services

Plugin {
    api: 1
    quick: ({ screenshot: { icon: "screenshot_region", title: "Screenshot",
        description: "Takes a screenshot.", run: () => screenshot.later() } })
    commands: ({ screenshot: words => screenshot.command(words) })
    completions: ({ screenshot: words => words.join(" ") === "monitor"
        ? Quickshell.screens.map(s => [s.name, Monitors.nameOf(s.name)]) : [] })

    Screenshot { id: screenshot }
}

// SPDX-License-Identifier: GPL-3.0-or-later
// Wallpapers, themes and accents, through loom.

import QtQuick
import Quickshell
import qs.config
import qs.plugins

Plugin {
    readonly property color background: Config.theme.background
    readonly property bool dark: background.hslLightness <= 0.5

    items: ["theme"]
    panels: ({ look: ["theme"] })
    quick: ({
        theme: {
            icon: dark ? "dark_mode" : "light_mode",
            title: "Dark mode",
            description: "Switches loom between dark and light. The arrow opens the wallpapers and themes.",
            on: dark,
            run: () => Quickshell.execDetached(["loom", "mode", dark ? "light" : "dark"]),
            panel: "look"
        },
        look: { icon: "palette", title: "Look", description: "Opens the wallpapers and themes.", panel: "look" }
    })
}

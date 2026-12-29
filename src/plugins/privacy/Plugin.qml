// SPDX-License-Identifier: GPL-3.0-or-later
// Tells when a program listens to the microphone or sees the screen.

import qs.plugins

Plugin {
    items: ["privacy"]
    quick: ({
        privacy: {
            icon: Privacy.screenShared ? "screen_share" : "microphone",
            title: "Privacy",
            description: "Who listens to the microphone or sees the screen.",
            text: Privacy.names.join(", ") || "Nobody listens",
            on: Privacy.names.length > 0,
            panel: "privacy"
        }
    })
    panels: ({ privacy: ["privacy", "volume"] })
}

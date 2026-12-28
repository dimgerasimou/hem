// SPDX-License-Identifier: GPL-3.0-or-later
// Tells when a program listens to the microphone or sees the screen.

import qs.plugins

Plugin {
    items: ["privacy"]
    panels: ({ privacy: ["privacy", "volume"] })
}

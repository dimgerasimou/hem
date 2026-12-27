// SPDX-License-Identifier: GPL-3.0-or-later
// What the buttons are called.
pragma Singleton

import Quickshell

Singleton {
    readonly property var all: ({ lock: "Lock", logout: "Log out", suspend: "Suspend",
        hibernate: "Hibernate", reboot: "Reboot", shutdown: "Shut down" })
}

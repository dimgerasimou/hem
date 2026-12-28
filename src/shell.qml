// SPDX-License-Identifier: GPL-3.0-or-later
// hem: a desktop shell for Hyprland. Each part has its own folder:
//   config/    the settings (options are described in schema/)
//   services/  what the computer is doing: audio, brightness, language...
//   bar/       the bar, with a file for each of its items
//   panels/    what opens from the bar
//   popup/     what shows for a moment when something changes
//   notifications/    the ones that just came
//   plugins/   finds the plugins; each has a folder with everything of it
//   common/    shared by everything on screen

import QtQuick
import Quickshell
import qs.bar
import qs.notifications
import qs.popup
import qs.services

ShellRoot {
    // edit and see it live with `make run`; an installed hem stays as it is
    Component.onCompleted: Quickshell.watchFiles = Quickshell.env("HEM_DEV") === "1"

    // singletons start when first used
    readonly property var commands: Commands

    Bar {
        id: bar
        popup: popup
    }
    Popup {
        id: popup
        bar: bar
    }
    Notices { bar: bar }
}

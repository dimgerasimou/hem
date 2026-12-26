// SPDX-License-Identifier: GPL-3.0-or-later
// hem: a desktop shell for Hyprland. Each part has its own folder:
//   config/    the settings (options are described in schema/)
//   services/  what the computer is doing: audio, brightness, language...
//   popup/     what shows for a moment when something changes
//   power/     the power menu
//   common/    shared by everything on screen

import QtQuick
import Quickshell
import qs.popup
import qs.power
import qs.services

ShellRoot {
    // edit and see it live with `make run`; an installed hem stays as it is
    Component.onCompleted: Quickshell.watchFiles = Quickshell.env("HEM_DEV") === "1"

    // singletons start when first used
    readonly property var commands: Commands

    Popup {}
    PowerMenu {}
}

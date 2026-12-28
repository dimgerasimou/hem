// SPDX-License-Identifier: GPL-3.0-or-later
// Runs one file of a plugin, which HEM_PROGRAM names, as a program of its own.
// It gets the settings of its plugin, and no other plugin starts.

import QtQuick
import Quickshell
import qs.common
import qs.config
import qs.panels
import qs.plugins
import qs.services

ShellRoot {
    id: root

    readonly property var plugins: Plugins

    Component.onCompleted: {
        Quickshell.watchFiles = false;
        const program = Qt.createComponent(`file://${Quickshell.env("HEM_PROGRAM")}`);
        if (program.status === Component.Ready) {
            program.createObject(root);
        } else {
            console.warn(program.errorString());
            Qt.exit(1);
        }
    }
}

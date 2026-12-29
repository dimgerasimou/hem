// SPDX-License-Identifier: GPL-3.0-or-later
// How far the battery of an MSI laptop charges, through msiecctl.

import QtQml
import Quickshell.Io
import qs.plugins
import qs.services

Plugin {
    id: root
    api: 1

    property int limit: 0           // percent, or 0 if it isn't known
    readonly property bool limited: limit > 0 && limit < 100

    quick: ({
        charge_limit: {
            there: limit > 0,
            icon: "battery_saver",
            title: "Charge limit",
            description: "Stops charging before the battery is full, so it lasts for more years.",
            text: limited ? `Up to ${limit}%` : "Charges fully",
            on: limited,
            run: () => {
                writer.command = ["msiecctl", "--set", `charge_end=${limited ? 100 : Plugins.options.msiecctl.charge_limit}`];
                writer.running = true;
            }
        }
    })

    Process {
        id: writer
        onExited: reader.running = true
    }
    Process {
        id: reader
        running: true
        command: ["sh", "-c", "msiecctl --get charge_end 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: root.limit = parseInt(text) || 0 }
    }
    // something else may have changed it
    Connections {
        target: Commands
        function onOpenPanelChanged() {
            if (Commands.openPanel === "quick")
                reader.running = true;
        }
    }
}

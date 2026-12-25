// SPDX-License-Identifier: GPL-3.0-or-later
// Everything hem asks of Hyprland, and the only file that knows it is
// Hyprland. The rest of hem uses only what is declared at the top.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Singleton {
    id: root

    // the name of the monitor in use, such as "eDP-1", or ""
    readonly property string activeMonitor: Hyprland.focusedMonitor?.name ?? ""

    // the keyboard language, as the compositor calls it
    property string language: ""
    signal languageSwitched()

    // a key bind sent hem a command, such as "volume up"
    signal command(line: string)

    // true if a window fills the whole monitor; a maximized one doesn't
    function isFullscreen(monitor) {
        const workspace = Hyprland.monitors.values.find(m => m.name === monitor)?.activeWorkspace;
        return Hyprland.toplevels.values.some(w =>
            w.workspace === workspace && (w.lastIpcObject.fullscreen ?? 0) >= 2);
    }

    // ---- Hyprland

    // Hyprland also reports a keyboard that was just plugged in or whose
    // settings were read again, so remember what each one had.
    property var _keyboards: ({})

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "custom" && event.data.startsWith("hem "))
                root.command(event.data.slice(4));
            else if (event.name === "activelayout")
                root._layout(...event.parse(2));
            else if (event.name === "fullscreen")
                windows.restart();
        }
    }

    function _layout(keyboard, layout) {
        const before = _keyboards[keyboard];
        _keyboards[keyboard] = layout;
        if (before === undefined || before === layout)
            return;
        language = layout;
        languageSwitched();
    }

    // the event doesn't say which window, so read them again
    Timer {
        id: windows
        interval: 50
        onTriggered: Hyprland.refreshToplevels()
    }

    Process {
        running: Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ? true : false
        command: ["hyprctl", "-j", "devices"]
        stdout: StdioCollector {
            onStreamFinished: {
                let keyboards = [];
                try {
                    keyboards = JSON.parse(text).keyboards;
                } catch (e) {
                    console.warn(`can't read the keyboards from hyprctl: ${e}`);
                }
                for (const k of keyboards) {
                    root._keyboards[k.name] = root._keyboards[k.name] ?? k.active_keymap;
                    if (k.main)
                        root.language = root._keyboards[k.name];
                }
            }
        }
    }
}

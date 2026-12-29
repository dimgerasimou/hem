// SPDX-License-Identifier: GPL-3.0-or-later
// What hem asks of the compositor. A plugin with the name of one, such as
// "hyprland", has a Compositor.qml that is a PluginCompositor and sets or
// replaces what it can do. What is here works on others too, as far as it can.

import QtQuick
import Quickshell
import Quickshell.Wayland

Scope {
    id: root

    // the name of the monitor in use, such as "eDP-1", or ""
    property string activeMonitor: _lastWindow?.screens[0]?.name ?? ""

    // hem's own panels take the keyboard from it
    property Toplevel _lastWindow: null
    Connections {
        target: ToplevelManager
        function onActiveToplevelChanged() {
            root._lastWindow = ToplevelManager.activeToplevel ?? root._lastWindow;
        }
    }

    // the title of the window in use, or ""
    property string windowTitle: ToplevelManager.activeToplevel?.title ?? ""

    // the keyboard language, as the compositor calls it
    property string language: ""
    signal languageSwitched()
    function nextLanguage() {}

    // What each monitor shows, by its name: { layout, tags }, and each tag
    // is { number, selected, occupied, urgent, elsewhere }. Tags are the
    // workspaces when the compositor has no tags; layout may be "".
    property var desks: ({})

    // Warmer colours for the evening. readNightLight is called before it shows, for
    // when nothing tells that it changed.
    property bool hasNightLight: false
    property bool nightLight: false
    function readNightLight() {}
    function setNightLight(on) {}

    // a key bind sent hem a command, such as "volume up"
    signal command(line: string)

    // true if a window fills the whole monitor; a maximized one doesn't
    function isFullscreen(monitor) {
        const window = ToplevelManager.activeToplevel;
        return (window?.fullscreen ?? false) && window.screens.some(s => s.name === monitor);
    }

    // Runs a shell command, outside of hem if it can, so that it goes on when hem
    // ends with the session.
    function run(command) {
        Quickshell.execDetached(["sh", "-c", command]);
    }

    // goes to a window of a program, known by any of these names
    function focusApp(names) {
        ToplevelManager.toplevels.values.find(w => isApp(w.appId, names))?.activate();
    }
    function isApp(app, names) {
        const short = name => name.toLowerCase().split(".").pop();
        return app !== "" && names.some(n => n.toLowerCase() === app.toLowerCase() || short(n) === short(app));
    }

    // The windows that belong to a monitor, in the order they are on it: { address,
    // title, app, tag, x, y, width, height, floating, recent, urgent, picture }.
    // The place is in parts of the monitor, recent is 0 for the last one used, and
    // picture is for a ScreencopyView.
    function windowsOn(monitor) {
        return [];
    }
    // The scratchpads that were last on a monitor, for those that have windows: tags
    // whose number is below 0, with a `name`. The window functions take them too.
    function scratchpadsOn(monitor) {
        return [];
    }
    // asks where they are, which these two then tell
    function readWindows() {}

    // goes to the tag, and to that window unless it is ""
    function showWindow(monitor, tag, address) {}
    function moveWindow(monitor, address, tag) {}
    function closeWindow(address) {}

    function showTag(monitor, number) {}
    // shows it along with the others, or no longer
    function toggleTag(monitor, number) {}

    // the ones to choose from
    property var layouts: []
    function setLayout(monitor, name) {}
    function nextLayout(monitor) {}
    // one window at a time, or back
    function toggleFullLayout(monitor) {}

    // How windows with that namespace come and go: "fade", "grow", or the edge
    // they slide from. The compositor moves them, in step with the monitor.
    function animate(namespace, entrance) {}
}

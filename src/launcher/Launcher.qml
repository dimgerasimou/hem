// SPDX-License-Identifier: GPL-3.0-or-later
// Opens the launcher where launcher.toml wants it: from the bar as one of its
// panels, or in a window of its own.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.bar
import qs.common
import qs.config
import qs.services

Scope {
    id: root

    required property Bar bar
    property bool open: false
    property var screen: null
    readonly property bool opened: open || Commands.openPanel === "launcher"
    readonly property string position: Config.launcher.position
    readonly property bool fromBar: position === "bar" || position === "auto" && bar.island

    Component.onCompleted: Compositor.animate("hem-launcher", "fade")

    // The same section again closes it. Another one takes its place, and so does
    // another menu.
    function show(section, another) {
        const monitor = Monitors.active;
        const wasOpen = opened;
        const changes = section !== Launch.section || another;
        if (!wasOpen || changes)
            Launch.show(section);
        if (wasOpen && changes)
            return;
        if (Commands.openPanel === "launcher" || !open && fromBar && bar.isOn(monitor)) {
            Commands.panel("launcher", monitor);
            return;
        }
        if (!open) {
            screen = Quickshell.screens.find(s => s.name === monitor) ?? Quickshell.screens[0];
            contents.prepare();
        }
        open = !open;
    }

    Connections {
        target: Commands
        function onLauncher(section) { root.show(section, false); }
        function onMenu(folder, prompt) {
            const again = root.opened && Launch.section === "menu" && Menu.hint === prompt.trim();
            if (again)
                Menu.refuse(folder);
            else
                Menu.start(folder, prompt);
            root.show("menu", !again);
        }
        function onOpenPanelChanged() {
            if (Commands.openPanel !== "")
                root.open = false;
        }
    }
    Connections {
        target: Compositor
        function onActiveMonitorChanged() {
            if (root.screen && Compositor.activeMonitor !== root.screen.name)
                root.open = false;
        }
    }

    // a click anywhere else closes it
    PanelWindow {
        screen: root.screen
        visible: root.open
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "hem-panel-elsewhere"
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: root.open = false
        }
    }

    // it keeps one size, with room for the longest list
    PanelWindow {
        id: window

        readonly property bool upwards: root.position === "bottom"

        screen: root.screen
        visible: root.open
        anchors {
            top: root.position === "top"
            bottom: upwards
        }
        margins {
            top: Config.px(16)
            bottom: Config.px(16)
        }
        implicitWidth: Config.px(Config.launcher.width + 32)
        implicitHeight: Math.min(contents.item?.highest ?? 0, (screen?.height ?? 0) * 0.9) + 2 * contents.edge
        color: "transparent"
        mask: Region { item: card }
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "hem-launcher"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        BackgroundEffect.blurRegion: Config.hem.blur ? blur : null

        Region {
            id: blur
            item: card
            radius: card.radius
        }

        Spring {
            id: cardHeight
            still: Config.launcher.animation === "none" || !window.backingWindowVisible
            stiffness: 500
            target: contents.wanted.height
        }

        Glass {
            id: card
            y: window.upwards ? parent.height - height : 0
            width: parent.width
            height: cardHeight.value
            radius: Config.px(22)
            clip: true
            Keys.onEscapePressed: root.open = false

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
            }
            PanelContents {
                id: contents
                name: "launcher"
                open: root.open
                onDone: root.open = false
            }
        }
    }
}

// SPDX-License-Identifier: GPL-3.0-or-later
// The window with the buttons, and its keys. It is only as big as they are, as
// Hyprland draws and blurs all of it again whenever something in it moves.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.config
import qs.plugins

PanelWindow {
    id: window

    required property var menu
    readonly property PowerDock dock: buttons.item as PowerDock

    function at(edge) {
        return dock !== null && Placement.at(Plugins.options.power, edge);
    }

    anchors {
        top: at("top")
        bottom: at("bottom")
        left: at("left")
        right: at("right")
    }
    margins {
        top: Plugins.options.power.distance
        bottom: Plugins.options.power.distance
        left: Plugins.options.power.distance
        right: Plugins.options.power.distance
    }
    implicitWidth: buttons.item?.implicitWidth ?? 0
    implicitHeight: buttons.item?.implicitHeight ?? 0
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "hem-power-buttons"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    BackgroundEffect.blurRegion: Config.hem.blur && dock ? dockBlur : null

    Region {
        id: dockBlur
        item: window.dock?.panel ?? null
        radius: window.dock?.panel.radius ?? 0
        Region {
            item: window.dock?.label ?? null
            radius: window.dock?.label?.radius ?? 0
        }
    }

    Item {
        anchors.fill: parent
        focus: true

        Keys.onPressed: event => {
            event.accepted = true;
            switch (event.key) {
            case Qt.Key_Escape:
                window.menu.open = false;
                break;
            case Qt.Key_Left:
            case Qt.Key_Up:
            case Qt.Key_Backtab:
                window.menu.move(-1);
                break;
            case Qt.Key_Right:
            case Qt.Key_Down:
            case Qt.Key_Tab:
                window.menu.move(1);
                break;
            case Qt.Key_Return:
            case Qt.Key_Enter:
            case Qt.Key_Space:
                if (!event.isAutoRepeat && window.menu.selected !== "")
                    window.menu.choose(window.menu.selected);
                break;
            default:
                const key = LatinKeys.of(event);
                const button = window.menu.buttons.find(b => Plugins.options.power.keys[b] === key);
                if (button && !event.isAutoRepeat)
                    window.menu.choose(button);
            }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: window.menu.open = false
        }

        Loader {
            id: buttons
            anchors.fill: parent
            sourceComponent: Plugins.options.power.style === "dock" ? dockButtons : fullButtons
        }
    }

    Component {
        id: dockButtons
        PowerDock {
            menu: window.menu
            screen: window.screen
        }
    }

    Component {
        id: fullButtons
        PowerFull {
            menu: window.menu
            screen: window.screen
        }
    }
}

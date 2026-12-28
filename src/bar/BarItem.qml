// SPDX-License-Identifier: GPL-3.0-or-later
// What every item is: as long as what is in it, with the mouse on it and the
// commands from its section in bar.toml, or in the file of its plugin.

import QtQuick
import qs.common
import qs.config
import qs.plugins
import qs.services

Item {
    id: item

    required property var bar
    required property string name
    default property alias content: grid.data

    property bool shown: true
    property alias spacing: grid.spacing
    property var options: Plugins.itemOptions(name) ?? Config.bar[name] ?? {}
    readonly property bool hovered: mouse.containsMouse
    readonly property bool clickable: ["click", "right_click", "middle_click"].some(c => options[c])

    readonly property bool opened: bar.opening?.button === item

    Component.onCompleted: bar.items[name] = item
    Component.onDestruction: {
        if (bar?.items[name] === item)
            delete bar.items[name];
    }

    readonly property bool present: extent.value > 0.5
    property int ends: bar.unit(9)                  // the room at both
    readonly property int wanted: Math.max(bar.itemSize, Math.ceil(bar.vertical ? grid.height : grid.width) + 2 * ends)

    width: bar.vertical ? bar.itemSize : extent.value
    height: bar.vertical ? extent.value : bar.itemSize

    function act(what) {
        const command = (options[what] ?? "").replace(/\{monitor\}/g, bar.screen.name);
        if (command.startsWith("hem "))
            Commands.run(command.slice(4));
        else if (command !== "")
            Compositor.run(command);
    }

    // true if a text with this setting shows now; there is no room when standing
    function shows(when) {
        return !bar.vertical && (when === "always" || when === "hover" && hovered);
    }

    BarSpring {
        id: extent
        bar: item.bar
        target: item.shown ? item.wanted : 0
        // it moves everything next to it, so it never swings
        stiffness: 700
        damping: 1
    }

    Rectangle {
        anchors.fill: parent
        scale: body.scale
        radius: Math.min(width, height) / 2 * item.bar.roundness
        color: Config.theme.text
        opacity: item.opened || item.clickable && item.hovered ? 0.13 : 0
        Behavior on opacity { NumberAnimation { duration: 150 } }
    }

    MouseArea {
        id: mouse
        // up to the edge of the screen, where it is easiest to hit
        readonly property int reach: item.bar.distance + item.bar.padding
        anchors {
            fill: parent
            topMargin: item.bar.position === "top" ? -reach : 0
            bottomMargin: item.bar.position === "bottom" ? -reach : 0
            leftMargin: item.bar.position === "left" ? -reach : 0
            rightMargin: item.bar.position === "right" ? -reach : 0
        }
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: event => item.act({ [Qt.LeftButton]: "click", [Qt.RightButton]: "right_click",
            [Qt.MiddleButton]: "middle_click" }[event.button])

        WheelSteps { id: steps }
        onWheel: event => {
            const by = steps.of(event);
            for (let i = 0; i < Math.abs(by); i++)
                item.act(by > 0 ? "scroll_up" : "scroll_down");
        }
    }

    Item {
        id: body
        anchors.fill: parent
        clip: extent.running
        scale: mouse.pressed && item.clickable ? 0.93 : 1
        opacity: Math.min(1, extent.value / item.bar.itemSize)
        Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }

        Grid {
            id: grid
            // from its beginning, so only its end moves when it gets longer
            x: item.bar.vertical ? (parent.width - width) / 2 : Math.round((item.wanted - width) / 2)
            y: item.bar.vertical ? Math.round((item.wanted - height) / 2) : (parent.height - height) / 2
            rows: item.bar.vertical ? -1 : 1
            columns: item.bar.vertical ? 1 : -1
            spacing: item.bar.unit(7)
            horizontalItemAlignment: Grid.AlignHCenter
            verticalItemAlignment: Grid.AlignVCenter
        }
    }
}

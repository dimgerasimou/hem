// SPDX-License-Identifier: GPL-3.0-or-later
// The bar as an island, or as a notch: one piece that changes its shape for the
// popup and the panels, with pills beside it.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.config
import qs.notifications
import qs.popup
import qs.services

BarBase {
    id: window

    required property Popup popup               // it shows this one
    required property var notices               // and these notifications
    readonly property bool notch: style === "notch"
    property string panel                       // the last one that was open
    readonly property string shown: panels.open ? panel : notices.length > 0 ? "notices"
        : popup.visible && popup.insideBar(screen) ? "popup" : "rest"

    // While it shows its items it is as long as they are. Otherwise it goes
    // where springs take it, until it is back.
    property bool resting: true
    readonly property size wanted: shown === "rest" ? lying(middle.length, thickness)
        : shown === "popup" ? message.wanted : shown === "notices" ? stack.wanted
        : (contents(shown)?.wanted ?? Qt.size(0, 0))
    onWantedChanged: follow()
    onStillChanged: follow()

    function follow() {
        if (shown !== "rest")
            resting = false;
        const along = vertical ? wanted.height : wanted.width;
        for (const spring of [islandLength, islandDepth])
            spring.still = still || resting;
        // an even number, so both ends are on whole pixels
        islandLength.target = shown === "rest" ? along : 2 * Math.ceil(along / 2);
        islandDepth.target = vertical ? wanted.width : wanted.height;
    }
    function arrive() {
        if (shown === "rest" && !islandLength.running && !islandDepth.running)
            resting = true;
    }

    // it swings less on its way back, where it is small
    component Shape: BarSpring {
        bar: window
        damping: !window.fluid ? 1 : window.shown === "rest" ? 0.85 : 0.75
    }
    Shape {
        id: islandLength
        onRunningChanged: window.arrive()
    }
    Shape {
        id: islandDepth
        onRunningChanged: window.arrive()
    }

    function lying(along, across) {
        return vertical ? Qt.size(across, along) : Qt.size(along, across);
    }

    // whole pixels only at rest, or it would stutter; it glides the last half
    readonly property real centre: length / 2 - half
    property real half: shown === "rest" && middle.length % 2 === 1 ? 0.5 : 0
    Behavior on half { NumberAnimation { duration: 200 } }

    readonly property int round: Math.min(islandLength.value / 2, islandDepth.value / 2, Config.px(26)) * roundness
    readonly property int corners: notch ? Math.min(look.corners, thickness - round, islandLength.value) : 0

    // ---- hiding

    busy: opening !== null || shown !== "rest" || ends.item?.touched === true
    // it leaves as the popup, and has its items again when it is gone
    property bool leaving: false
    onShownChanged: leaving = shown === "rest" && settled && hides && !touched && opening === null && away.value < room
    onOutChanged: if (out) leaving = false
    Connections {
        target: window.away
        function onRunningChanged() {
            if (!window.away.running)
                window.leaving = false;
        }
    }

    // ---- the window

    // It keeps one size, because the compositor can't resize it smoothly: there
    // is room for the panels, and for the items as far as they have ever gone.
    property int span: 0
    property int panelSpan: 0           // the same for the panels
    property int panelReach: 0
    readonly property size panelNeeds: contents(panel)?.wanted ?? Qt.size(0, 0)
    onPanelNeedsChanged: {
        const room = length => Math.ceil((length + Config.px(60)) / 400) * 400;
        panelSpan = Math.max(panelSpan, room(vertical ? panelNeeds.height : panelNeeds.width));
        panelReach = Math.max(panelReach, distance + room(vertical ? panelNeeds.width : panelNeeds.height));
    }
    readonly property int needed: middle.length + 2 * (Math.max(before.length, after.length) + (look.gap ?? 0) + corners)
    onNeededChanged: span = Math.max(span, Math.ceil(needed / 400) * 400)
    readonly property int along: Math.min(Math.max(span, panelSpan, Config.px(860)), vertical ? screen.height : screen.width)
    offset: ((vertical ? screen.height : screen.width) - length) / 2

    visible: Commands.bar.on || panels.open
    anchors {
        top: position === "top"
        bottom: position === "bottom"
        left: position === "left"
        right: position === "right"
    }
    implicitWidth: vertical ? Math.max(distance + Config.px(680), panelReach) : along
    implicitHeight: vertical ? along : Math.min(Math.max(distance + Config.px(800), panelReach), screen.height)
    exclusiveZone: reserves ? room : 0
    wide: false
    // above what closes the panels, and a key can open one over a fullscreen window
    WlrLayershell.layer: opening ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.keyboardFocus: panels.open || stack.typing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // up to the edge of the screen, where it is easiest to hit
    component Reach: Region {
        property real start
        property real length
        property real depth: window.thickness
        readonly property int reach: Math.ceil(window.distance + depth)
        readonly property int from: window.edgeFirst ? 0 : window.depth - reach
        x: window.vertical ? from : Math.floor(start)
        y: window.vertical ? Math.floor(start) : from
        width: window.vertical ? reach : Math.ceil(length)
        height: window.vertical ? Math.ceil(length) : reach
    }
    // The popup is often shorter than the items, but the mouse that made it show
    // may be at their end, and goes on scrolling there.
    readonly property real reached: shown === "popup" ? Math.max(islandLength.value, middle.length) : islandLength.value
    mask: Reach {
        start: window.centre - window.reached / 2
        length: window.reached
        depth: window.out ? islandDepth.value : window.line - window.distance
        regions: [
            Reach { start: before.along; length: panels.open || !window.out ? 0 : before.length },
            Reach { start: after.along; length: panels.open || !window.out ? 0 : after.length }
        ]
    }

    BackgroundEffect.blurRegion: Config.hem.blur ? blur : null
    Region {
        id: blur
        x: Math.round(island.x)
        y: Math.round(island.y)
        width: Math.round(island.width)
        height: Math.round(island.height)
        radius: window.round
        topLeftRadius: window.notch && window.edgeFirst ? 0 : window.round
        topRightRadius: window.notch && ["top", "right"].includes(window.position) ? 0 : window.round
        bottomLeftRadius: window.notch && ["bottom", "left"].includes(window.position) ? 0 : window.round
        bottomRightRadius: window.notch && !window.edgeFirst ? 0 : window.round
        regions: [firstCorner, lastCorner, ...(aside.value < 0.5 ? [...before.regions, ...after.regions] : [])]
    }
    component Corner: BarCorner {
        bar: window
        size: window.corners
        across: window.edgeFirst ? -window.away.value : window.depth - size + window.away.value
    }
    Corner {
        id: firstCorner
        along: island.along - size
        after: false
    }
    Corner {
        id: lastCorner
        along: island.along + islandLength.value
        after: true
    }

    // ---- at the ends of the screen

    LazyLoader {
        id: ends
        active: window.look.far_left?.length > 0 || window.look.far_right?.length > 0
        BarEnds { island: window }
    }

    // ---- the panels

    function contents(name) {
        return pieces.itemAt(Object.keys(Commands.panels).indexOf(name))?.contents;
    }

    BarOpening {
        id: panels
        bar: window
        onOpenChanged: {
            Commands.inIsland = open;
            if (open)
                Commands.openPanel = window.panel;
            else if (Commands.openPanel === window.panel)
                Commands.openPanel = "";
        }
    }
    BarPanels {
        id: panelsBeside
        bar: window
    }

    // the item in a pill that a panel opens at, or null if it opens in the island
    function pillFor(name) {
        if (look.all_panels || !Commands.bar.on || Commands.panels[name].length === 0)
            return null;
        const item = itemFor(name, [items, ends.item?.items ?? {}]);
        for (let i = item; i; i = i.parent) {
            if (i === middle)
                return null;
        }
        return item;
    }
    Connections {
        target: Commands
        function onPanel(name, monitor) {
            if (monitor !== window.screen.name)
                return;
            if (panels.open && window.panel === name) {
                panels.open = false;
                return;
            }
            const pill = window.pillFor(name);
            if (pill) {
                const far = ends.item && pill.QsWindow.window === ends.item;
                (far ? ends.item.panels : panelsBeside).toggle(name, pill);
                return;
            }
            window.contents(name).prepare();
            window.panel = name;
            panels.open = true;
            Commands.openPanel = name;
        }
    }

    // ---- what is on screen

    // the pills beside it go behind a panel
    BarSpring {
        id: aside
        bar: window
        damping: 1
        target: panels.open ? 1 : 0
    }
    BarSide {
        id: before
        bar: window
        entries: window.look.left ?? []
        pills: true
        along: island.along - (gap + length) * (1 - 0.6 * aside.value)
        opacity: 1 - aside.value
    }
    BarSide {
        id: after
        bar: window
        entries: window.look.right ?? []
        pills: true
        along: island.along + islandLength.value + gap - (gap + length) * 0.6 * aside.value
        opacity: 1 - aside.value
    }

    Item {
        id: island
        readonly property real along: window.centre - islandLength.value / 2
        readonly property real across: window.edgeFirst ? window.distance - window.away.value
            : window.depth - window.distance - islandDepth.value + window.away.value
        x: window.vertical ? across : along
        y: window.vertical ? along : across
        width: window.vertical ? islandDepth.value : islandLength.value
        height: window.vertical ? islandLength.value : islandDepth.value
    }

    Glass {
        visible: !window.notch && islandLength.value >= 1
        x: island.x
        y: island.y
        width: island.width
        height: island.height
        radius: window.round
        color: window.background
        border.width: window.look.border ? Config.theme.border_width : 0
    }
    NotchShape {
        visible: window.notch && islandLength.value >= 1
        x: island.x + (island.width - width) / 2
        y: island.y + (island.height - height) / 2
        bar: window
        length: islandLength.value
        depth: islandDepth.value
        round: window.round
        corners: window.corners
    }

    // cuts off what doesn't fit yet, but reaches to the edge of the screen
    Item {
        id: frame
        x: window.position === "left" ? 0 : island.x
        y: window.position === "top" ? 0 : island.y
        width: island.width + (window.vertical ? window.distance : 0)
        height: island.height + (window.vertical ? 0 : window.distance)
        clip: true

        IslandPiece {
            bar: window
            x: -frame.x
            y: -frame.y
            width: window.width
            height: window.height
            on: window.shown === "rest" && !window.leaving
            // They get smaller with the island, so it never cuts them off. Once
            // they are out of sight they are where the mouse expects them.
            transform: Scale {
                readonly property real fit: middle.parent.opacity === 0 || middle.length === 0 ? 1
                    : Math.min(1, islandLength.value / middle.length)
                origin.x: window.vertical ? window.across + window.thickness / 2 : window.centre
                origin.y: window.vertical ? window.centre : window.across + window.thickness / 2
                xScale: fit
                yScale: fit
            }

            BarSide {
                id: middle
                bar: window
                entries: window.look.items
                joined: true
                background: false
                along: window.centre - length / 2
            }
        }

        // Keeps the mouse off the items under a panel. Disabling them instead
        // would leave the one under the mouse marked. While the popup covers
        // them they still scroll.
        MouseArea {
            anchors.fill: parent
            enabled: panels.open || window.shown === "notices"
            hoverEnabled: true
            acceptedButtons: Qt.AllButtons
            onWheel: {}
        }

        Item {
            x: island.x - frame.x
            y: island.y - frame.y
            width: island.width
            height: island.height

            IslandPiece {
                bar: window
                anchors.fill: parent
                on: window.shown === "popup"
                visible: there
                PopupContent {
                    id: message
                    readonly property real fit: Math.min(1, parent.width / wanted.width, parent.height / wanted.height)
                    width: wanted.width
                    height: wanted.height
                    x: (parent.width - width) / 2
                    y: (parent.height - height) / 2
                    scale: fit
                    content: window.popup.content
                    live: window.shown === "popup"
                    style: window.vertical && upright ? "vertical" : "pill"
                    thickness: window.thickness
                }
                // a click puts it away
                MouseArea {
                    anchors.fill: parent
                    enabled: window.shown === "popup"
                    acceptedButtons: Qt.AllButtons
                    onClicked: window.popup.visible = false
                }
            }

            IslandPiece {
                bar: window
                width: stack.wanted.width
                height: stack.wanted.height
                x: window.vertical ? (window.edgeFirst ? 0 : parent.width - width) : (parent.width - width) / 2
                y: window.vertical ? (parent.height - height) / 2 : (window.edgeFirst ? 0 : parent.height - height)
                on: window.shown === "notices"
                enabled: on
                visible: there
                NoticeStack {
                    id: stack
                    anchors.fill: parent
                    entries: window.notices
                    upwards: window.position === "bottom"
                }
            }

            Repeater {
                id: pieces
                model: Object.keys(Commands.panels)
                IslandPiece {
                    required property string modelData
                    readonly property alias contents: contents
                    bar: window
                    on: window.shown === modelData
                    enabled: on
                    visible: there
                    width: contents.wanted.width
                    height: contents.wanted.height
                    x: window.vertical ? (window.edgeFirst ? 0 : parent.width - width) : (parent.width - width) / 2
                    y: window.vertical ? (parent.height - height) / 2 : (window.edgeFirst ? 0 : parent.height - height)
                    Keys.onEscapePressed: panels.open = false
                    PanelContents {
                        id: contents
                        name: parent.modelData
                        open: parent.on
                        onDone: panels.open = false
                    }
                }
            }
        }
    }

    // scrolling the popup goes on with what it shows, such as the volume
    MouseArea {
        readonly property var adjust: window.shown === "popup" ? window.popup.content.adjust : null
        enabled: !!adjust
        acceptedButtons: Qt.NoButton
        x: window.vertical ? frame.x : window.centre - width / 2
        y: window.vertical ? window.centre - height / 2 : frame.y
        width: window.vertical ? frame.width : window.reached
        height: window.vertical ? window.reached : frame.height

        WheelSteps { id: steps }
        onWheel: event => {
            const by = steps.of(event);
            for (let i = 0; i < Math.abs(by); i++)
                Commands.run(adjust(by > 0 ? "up" : "down"));
        }
    }
}

// SPDX-License-Identifier: GPL-3.0-or-later
// The tags of a monitor as small screens, under them its scratchpads, and what the keys and the mouse do.

import QtQuick
import Quickshell
import qs.common
import qs.config
import qs.plugins
import qs.services
import "arrange.js" as Arrange

Item {
    id: root

    required property var overview
    required property var screen
    readonly property string monitor: screen.name

    // a window begins small, and nothing should move until it has its size
    property bool ready: false
    readonly property bool sized: Math.abs(width - screen.width) < 2 && Math.abs(height - screen.height) < 2
    onSizedChanged: Qt.callLater(() => ready = true)

    readonly property bool still: Plugins.options.overview.animation === "none"
    readonly property var ownTags: (Compositor.desks[monitor]?.tags ?? []).filter(t =>
        Plugins.options.overview.show_empty || t.selected || t.occupied || t.urgent || t.elsewhere)
    readonly property var scratchpads: Compositor.scratchpadsOn(monitor)
    readonly property var tags: ownTags.concat(scratchpads)
    readonly property var windows: Compositor.windowsOn(monitor)

    property int tag: 0             // the chosen one, 0 is none, below 0 a scratchpad
    property string window: ""      // the chosen one, if any

    readonly property int gap: Config.px(24)
    readonly property int columns: Arrange.columns(ownTags.length)
    // where each one is, as { row, column, inRow }
    readonly property var cells: Arrange.cells(ownTags.length, scratchpads.length, columns)
    readonly property int rows: (cells[cells.length - 1]?.row ?? 0) + 1
    // as big as fits, but a few tags don't fill the screen
    readonly property real cellScale: Math.max(0.01, Math.min(0.45,
        (width * 0.94 - (columns - 1) * gap) / columns / width,
        (height * 0.94 - (rows - 1) * gap) / rows / height))
    readonly property real cellWidth: width * cellScale
    readonly property real cellHeight: height * cellScale

    function cellX(index) {
        const cell = cells[index] ?? { column: 0, inRow: 1 };
        return (width - cell.inRow * (cellWidth + gap) + gap) / 2 + cell.column * (cellWidth + gap);
    }
    function cellY(index) {
        return (height - rows * (cellHeight + gap) + gap) / 2 + (cells[index]?.row ?? 0) * (cellHeight + gap);
    }
    function indexOf(number) {
        return tags.findIndex(t => t.number === number);
    }
    function tagAt(x, y) {
        return tags.find((t, i) => x >= cellX(i) && x < cellX(i) + cellWidth && y >= cellY(i) && y < cellY(i) + cellHeight)?.number ?? 0;
    }

    // where each window is, by its address
    readonly property var places: {
        const places = {};
        tags.forEach((t, i) => {
            const all = Arrange.places(windows.filter(w => w.tag === t.number), cellWidth, cellHeight, Config.px(10));
            for (const address in all)
                places[address] = Object.assign(all[address], { x: cellX(i) + all[address].x, y: cellY(i) + all[address].y });
        });
        return places;
    }

    // the tag under a dragged window, on every monitor
    readonly property var drag: overview.drag
    readonly property int dropTag: drag ? tagAt(drag.mouseX - screen.x, drag.mouseY - screen.y) : 0
    onDropTagChanged: if (drag) choose(dropTag, drag.address)
    onDragChanged: if (drag && drag.address !== window) choose(dropTag, drag.address)

    Connections {
        target: root.overview
        function onDropped() {
            if (root.dropTag !== 0 && (root.monitor !== root.drag.from || root.dropTag !== root.drag.entry.tag))
                Compositor.moveWindow(root.monitor, root.drag.address, root.dropTag);
            else if (root.dropTag !== 0)
                root.overview.drag = null;
        }
    }

    function choose(number, address) {
        tag = number;
        window = address;
    }

    function moveBy(by) {
        const at = indexOf(tag);
        choose(tags[at < 0 ? 0 : (at + by + tags.length) % tags.length]?.number ?? 0, "");
    }
    function moveRow(by) {
        const at = indexOf(tag);
        if (at < 0)
            return moveBy(0);
        const row = tags.map((_, i) => i).filter(i => cells[i].row === cells[at].row + by);
        const far = i => Math.abs(cellX(i) - cellX(at));
        if (row.length > 0)
            choose(tags[row.reduce((best, i) => far(i) < far(best) ? i : best)].number, "");
    }

    function nextWindow(by) {
        const all = [].concat(...tags.map(t => windows.filter(w => w.tag === t.number)));
        const at = all.findIndex(w => w.address === window);
        // without a chosen window, begin with those of the chosen tag
        const to = at >= 0 ? at + by : Math.max(0, all.findIndex(w => indexOf(w.tag) >= indexOf(tag)));
        const next = all[(to + all.length) % all.length];
        if (next)
            choose(next.tag, next.address);
    }

    Component.onCompleted: {
        if (monitor === overview.monitor)
            tag = tags.find(t => t.selected)?.number ?? 0;
    }

    focus: true
    Keys.onPressed: event => {
        event.accepted = true;
        switch (event.key) {
        case Qt.Key_Escape:
            overview.open = false;
            return;
        case Qt.Key_Left:
            return moveBy(-1);
        case Qt.Key_Right:
            return moveBy(1);
        case Qt.Key_Up:
            return moveRow(-1);
        case Qt.Key_Down:
            return moveRow(1);
        case Qt.Key_Tab:
            return nextWindow(1);
        case Qt.Key_Backtab:
            return nextWindow(-1);
        case Qt.Key_Delete:
            if (window !== "" && !event.isAutoRepeat)
                Compositor.closeWindow(window);
            return;
        case Qt.Key_Return:
        case Qt.Key_Enter:
        case Qt.Key_Space:
            if (tag !== 0 && !event.isAutoRepeat)
                overview.go(monitor, tag, window);
            return;
        }
        const number = Number(LatinKeys.of(event));
        if (number > 0 && !event.isAutoRepeat && Compositor.desks[monitor]?.tags.some(t => t.number === number))
            overview.go(monitor, number, "");
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onClicked: root.overview.open = false
    }

    // It opens as if the tag in use, which fills the screen, moved away. From
    // 1000 to 0, as a spring stops at a small distance.
    Spring {
        id: zoom
        stiffness: 400
        target: root.still || root.ready ? 0 : 1000
        still: root.still || !root.ready
        Component.onCompleted: settle()
    }

    Item {
        id: content
        width: root.width
        height: root.height

        readonly property int from: Math.max(0, root.tags.findIndex(t => t.selected))
        readonly property real part: zoom.value / 1000
        readonly property real grown: 1 + (1 / root.cellScale - 1) * part
        readonly property real middleX: root.cellX(from) + root.cellWidth / 2
        readonly property real middleY: root.cellY(from) + root.cellHeight / 2
        transform: [
            Scale {
                origin.x: content.middleX
                origin.y: content.middleY
                xScale: content.grown
                yScale: content.grown
            },
            Translate {
                x: (root.width / 2 - content.middleX) * content.part
                y: (root.height / 2 - content.middleY) * content.part
            }
        ]

        Repeater {
            model: root.tags.length
            OverviewTag {
                required property int index
                entry: root.tags[index] ?? null
                place: root
                x: root.cellX(index)
                y: root.cellY(index)
                width: root.cellWidth
                height: root.cellHeight
            }
        }

        // around the chosen tag
        Rectangle {
            readonly property int at: root.indexOf(root.tag)
            readonly property int margin: Config.px(5)
            visible: at >= 0
            onVisibleChanged: if (visible) Qt.callLater(() => { ringX.settle(); ringY.settle(); })
            x: ringX.value - margin
            y: ringY.value - margin
            width: root.cellWidth + 2 * margin
            height: root.cellHeight + 2 * margin
            radius: Config.px(16) + margin
            color: "transparent"
            border.color: Config.theme.accent
            border.width: Config.px(3)

            Spring {
                id: ringX
                target: root.cellX(Math.max(0, root.indexOf(root.tag)))
                still: root.still || !root.ready
                Component.onCompleted: settle()
            }
            Spring {
                id: ringY
                target: root.cellY(Math.max(0, root.indexOf(root.tag)))
                still: root.still || !root.ready
                Component.onCompleted: settle()
            }
        }

        Repeater {
            model: ScriptModel { values: root.windows.map(w => w.address).filter(a => a in root.places) }
            OverviewWindow {
                required property string modelData
                address: modelData
                place: root
            }
        }

        // the part of a window from another monitor that is over this one
        Loader {
            readonly property var drag: root.drag
            active: drag !== null && drag.from !== root.monitor
                && x < root.width && x + drag.width > 0 && y < root.height && y + drag.height > 0
            x: drag ? drag.x - root.screen.x : 0
            y: drag ? drag.y - root.screen.y : 0
            z: 1000
            sourceComponent: WindowPicture {
                width: root.drag?.width ?? 0
                height: root.drag?.height ?? 0
                entry: root.drag?.entry ?? null
                chosen: true
            }
        }

        // above the windows
        Repeater {
            model: root.tags.length
            Rectangle {
                id: number
                required property int index
                readonly property var entry: root.tags[index] ?? null
                x: root.cellX(index) + Config.px(10)
                y: root.cellY(index) + Config.px(10)
                visible: entry?.occupied ?? false
                width: Math.max(height, name.implicitWidth + Config.px(18))
                height: Config.px(28)
                radius: height / 2
                color: entry?.urgent ? Config.theme.error : entry?.selected ? Config.theme.accent
                    : Qt.alpha(Config.theme.background, 0.85)
                Label {
                    id: name
                    anchors.centerIn: parent
                    text: number.entry?.name ?? number.entry?.number ?? ""
                    color: number.entry?.urgent || number.entry?.selected ? Config.theme.background : Config.theme.text
                    font.pixelSize: Config.px(14)
                }
            }
        }
    }
}

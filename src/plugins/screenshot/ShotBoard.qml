// SPDX-License-Identifier: GPL-3.0-or-later
// The picture of a monitor, the part of it that is chosen, and what is drawn on it.
// First a click takes the window under the mouse, and dragging takes an area. Then
// that part can be moved, changed and drawn on.

import QtQuick
import Quickshell.Wayland
import qs.common
import qs.config
import qs.services

Item {
    id: root

    required property var shot
    required property var screen
    required property real ratio        // pixels of the window for each of ours

    readonly property bool picks: shot.purpose === "color"
    readonly property bool reads: shot.purpose === "text"

    readonly property var whole: ({ x: 0, y: 0, width: width, height: height })
    readonly property var windows: shot.windowsOn(screen)
    // under the mouse, until something is chosen
    readonly property var under: !mouse.known || picks ? whole
        : windows.find(w => mouse.mouseX >= w.x && mouse.mouseX < w.x + w.width && mouse.mouseY >= w.y && mouse.mouseY < w.y + w.height) ?? whole

    property var area: null             // what is chosen, or dragged right now
    property bool chosen: false
    readonly property var shown: area ?? under
    readonly property bool mine: shot.monitor === screen.name

    property var marks: []              // as ShotMark describes them
    property var mark: null             // the one that is drawn right now
    property string tool: ""            // "" moves the area
    property color ink: Config.theme.error
    property int thickness: 4

    // pixels of the monitor for each of ours
    readonly property real sharp: still.hasContent
        ? Math.max(still.sourceSize.width, still.sourceSize.height) / Math.max(width, height) : 1
    function snap(value) {
        return Math.round(value * sharp) / sharp;
    }

    // from two corners, in any order
    function between(ax, ay, bx, by) {
        const x = snap(Math.max(0, Math.min(ax, bx)));
        const y = snap(Math.max(0, Math.min(ay, by)));
        return { x: x, y: y, width: snap(Math.min(width, Math.max(ax, bx))) - x, height: snap(Math.min(height, Math.max(ay, by))) - y };
    }

    function choose(part) {
        area = between(part.x, part.y, part.x + part.width, part.y + part.height);
        if (reads)
            return takeText();
        if (!shot.options.draw)
            return take(shot.options.copy, shot.options.save || !shot.options.copy);
        chosen = true;
        shot.monitor = screen.name;
        shot.chosen = true;
    }

    function back() {
        if (writer.active)
            writer.active = false;
        else if (tool !== "")
            tool = "";
        else if (chosen)
            reset();
        else
            shot.close();
    }
    function reset() {
        area = null;
        marks = [];
        mark = null;
        tool = "";
        chosen = false;
        shot.chosen = false;
    }

    function undo() {
        marks = marks.slice(0, -1);
    }
    function add(made) {
        marks = [...marks, made];
        mark = null;
    }

    function take(copy, save) {
        cutArea();
        shot.take(cut, area, sharp, ratio, copy, save);
    }
    function takeText() {
        cutArea();
        shot.takeText(cut, area, sharp, ratio);
    }
    function look() {
        shot.grab(cut, whole, sharp, ratio, picture => color.item?.read(picture));
    }
    function cutArea() {
        writer.done();
        cut.x = area.x;
        cut.y = area.y;
    }

    focus: true
    Keys.onPressed: event => {
        event.accepted = true;
        if (event.key === Qt.Key_Escape)
            return back();
        if (event.isAutoRepeat || shot.chosen && !chosen)
            return;
        const key = LatinKeys.of(event);
        const enter = event.key === Qt.Key_Return || event.key === Qt.Key_Enter;
        if (picks) {
            if (enter || event.key === Qt.Key_Space)
                color.item.copy();
        } else if (!chosen) {
            if (enter || event.key === Qt.Key_Space)
                choose(event.key === Qt.Key_Space ? whole : under);
        } else if (enter) {
            take(shot.options.copy, shot.options.save || !shot.options.copy);
        } else if (event.modifiers & Qt.ControlModifier) {
            if (event.nativeScanCode === 54 || event.key === Qt.Key_C)
                take(true, false);
            else if (event.nativeScanCode === 39 || event.key === Qt.Key_S)
                take(false, true);
            else if (event.nativeScanCode === 52 || event.key === Qt.Key_Z)
                undo();
            else if (event.nativeScanCode === 28 || event.key === Qt.Key_T)
                takeText();
        } else {
            const wanted = tools.all.find(t => t.key === key);
            if (wanted)
                tool = tool === wanted.name ? "" : wanted.name;
        }
    }

    // ---- what the screenshot is made of

    Item {
        id: cut
        width: root.width
        height: root.height
        clip: true

        Item {
            x: -cut.x
            y: -cut.y
            width: root.width
            height: root.height

            ScreencopyView {
                id: still
                anchors.fill: parent
                captureSource: root.screen
                onHasContentChanged: {
                    if (hasContent && root.picks)
                        root.look();
                }
            }
            Repeater {
                model: root.marks.length
                ShotMark {
                    required property int index
                    mark: root.marks[index] ?? null
                    picture: still
                }
            }
            ShotMark {
                mark: root.mark
                picture: still
            }
        }
    }

    // ---- above it

    Item {
        id: above
        anchors.fill: parent
        opacity: still.hasContent ? 1 : 0       // it feels the mouse before

        component Shade: Rectangle {
            color: "black"
            opacity: root.shot.options.dim
        }
        Shade {
            width: parent.width
            height: root.shown.y
        }
        Shade {
            y: root.shown.y + root.shown.height
            width: parent.width
            height: parent.height - y
        }
        Shade {
            y: root.shown.y
            width: root.shown.x
            height: root.shown.height
        }
        Shade {
            x: root.shown.x + root.shown.width
            y: root.shown.y
            width: parent.width - x
            height: root.shown.height
        }

        Rectangle {
            readonly property int line: Config.px(2)
            // around it, but not off the screen
            x: Math.max(0, root.shown.x - line)
            y: Math.max(0, root.shown.y - line)
            width: Math.min(root.width, root.shown.x + root.shown.width + line) - x
            height: Math.min(root.height, root.shown.y + root.shown.height + line) - y
            visible: !root.picks && (root.area !== null || mouse.containsMouse && !root.shot.chosen)
            color: "transparent"
            border.color: Config.theme.accent
            border.width: line
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: !root.shot.chosen || root.chosen
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: !root.chosen || root.tool !== "" ? Qt.CrossCursor : inside(mouseX, mouseY) ? Qt.SizeAllCursor : Qt.CrossCursor

            property bool known: false      // where it is
            property point from
            property var before: null       // the area, when it began to move
            property bool dragging: false

            // a copy, as the property itself would change along in what is drawn
            function start() {
                return Qt.point(from.x, from.y);
            }
            function inside(x, y) {
                const a = root.area;
                return a !== null && x >= a.x && x < a.x + a.width && y >= a.y && y < a.y + a.height;
            }

            onEntered: {
                known = true;
                if (!root.shot.chosen)
                    root.shot.monitor = root.screen.name;
            }
            onPressed: event => {
                known = true;
                writer.done();
                if (event.button === Qt.RightButton)
                    return root.back();
                if (root.picks)
                    return color.item.copy();
                from = Qt.point(event.x, event.y);
                dragging = false;
                before = null;
                if (!root.chosen)
                    return;
                if (root.tool === "text")
                    writer.start(event.x, event.y);
                else if (root.tool !== "")
                    root.mark = { kind: root.tool, color: root.ink, thickness: root.thickness, points: [start()] };
                else if (inside(event.x, event.y))
                    before = root.area;
            }
            onPositionChanged: event => {
                known = true;
                if (!(pressedButtons & Qt.LeftButton) || root.picks)
                    return;
                if (root.mark) {
                    const points = ["pen", "marker"].includes(root.tool) ? root.mark.points : [start()];
                    root.mark = Object.assign({}, root.mark, { points: [...points, Qt.point(event.x, event.y)] });
                    return;
                }
                if (root.tool !== "")
                    return;
                if (!dragging && Math.hypot(event.x - from.x, event.y - from.y) < Config.px(6))
                    return;
                dragging = true;
                if (before)
                    root.area = Object.assign({}, before, {
                        x: root.snap(Math.max(0, Math.min(root.width - before.width, before.x + event.x - from.x))),
                        y: root.snap(Math.max(0, Math.min(root.height - before.height, before.y + event.y - from.y)))
                    });
                else if (!root.chosen || root.marks.length === 0)
                    root.area = root.between(from.x, from.y, event.x, event.y);
            }
            onReleased: event => {
                if (event.button !== Qt.LeftButton || root.picks)
                    return;
                if (root.mark) {
                    if (root.mark.points.length > 1)
                        root.add(root.mark);
                    root.mark = null;
                } else if (dragging && (root.area.width < 4 || root.area.height < 4)) {
                    root.reset();
                } else if (!root.chosen) {
                    root.choose(dragging ? root.area : root.under);
                }
                dragging = false;
            }
            onWheel: event => {
                if (root.chosen && root.tool !== "")
                    root.thickness = Math.max(1, Math.min(16, root.thickness + Math.sign(event.angleDelta.y)));
            }
        }

        Rectangle {
            visible: root.mine && root.area === null
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Config.px(48)
            width: hint.implicitWidth + Config.px(36)
            height: Config.px(40)
            radius: height / 2
            color: Qt.alpha(Config.theme.background, 0.9)
            Label {
                id: hint
                anchors.centerIn: parent
                text: root.picks ? "Click to copy the color."
                    : root.reads ? "Drag over the text to copy, or click a window."
                    : "Click a window, or drag over an area. Space takes the whole monitor."
                font.pixelSize: Config.px(14)
            }
        }

        // to change the size
        Repeater {
            model: root.chosen && root.tool === "" && !mouse.dragging ? 8 : 0
            Rectangle {
                id: handle
                required property int index
                // -1, 0 or 1 from the middle, without the middle itself
                readonly property int across: [-1, 0, 1, -1, 1, -1, 0, 1][index]
                readonly property int along: [-1, -1, -1, 0, 0, 1, 1, 1][index]
                x: root.shown.x + root.shown.width * (across + 1) / 2 - width / 2
                y: root.shown.y + root.shown.height * (along + 1) / 2 - height / 2
                width: Config.px(12)
                height: width
                radius: width / 2
                color: Config.theme.accent
                border.color: Config.theme.background
                border.width: Config.px(2)

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -Config.px(6)
                    cursorShape: handle.across === 0 ? Qt.SizeVerCursor : handle.along === 0 ? Qt.SizeHorCursor
                        : handle.across === handle.along ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor
                    property var before
                    onPressed: before = root.area
                    onPositionChanged: event => {
                        const at = mapToItem(root, event.x, event.y);
                        const b = before;
                        const part = root.between(
                            handle.across > 0 ? b.x : handle.across < 0 ? at.x : b.x,
                            handle.along > 0 ? b.y : handle.along < 0 ? at.y : b.y,
                            handle.across > 0 ? at.x : b.x + b.width,
                            handle.along > 0 ? at.y : b.y + b.height);
                        if (part.width >= 4 && part.height >= 4)
                            root.area = part;
                    }
                }
            }
        }

        // how big it is
        Rectangle {
            visible: root.area !== null && root.tool === ""
            x: Math.max(Config.px(8), Math.min(parent.width - width - Config.px(8), root.shown.x))
            y: root.shown.y > height + Config.px(14) ? root.shown.y - height - Config.px(10) : root.shown.y + Config.px(10)
            width: size.implicitWidth + Config.px(20)
            height: Config.px(28)
            radius: height / 2
            color: Qt.alpha(Config.theme.background, 0.9)
            Label {
                id: size
                anchors.centerIn: parent
                text: `${Math.round(root.shown.width * root.sharp)} × ${Math.round(root.shown.height * root.sharp)}`
                font.pixelSize: Config.px(13)
                font.features: ({ "tnum": 1 })
            }
        }

        Loader {
            id: color
            active: root.picks
            visible: root.mine && mouse.mouseX + mouse.mouseY > 0       // both 0 until the mouse moves
            sourceComponent: ShotColor {
                board: root
                mouseX: mouse.mouseX
                mouseY: mouse.mouseY
            }
        }

        Loader {
            id: writer
            active: false

            function start(x, y) {
                active = true;
                item.x = x;
                item.y = y - item.height / 2;
                item.forceActiveFocus();
            }
            function done() {
                if (!active)
                    return;
                if (item.text !== "")
                    root.add({ kind: "text", color: root.ink, thickness: root.thickness, text: item.text, points: [Qt.point(item.x, item.y)] });
                active = false;
            }
            onActiveChanged: if (!active) root.forceActiveFocus()

            sourceComponent: TextInput {
                color: root.ink
                font.family: Config.hem.font
                font.pixelSize: ShotStyle.letters(root.thickness)
                font.weight: Font.Bold
                cursorVisible: true
                onAccepted: writer.done()
                Keys.onEscapePressed: writer.active = false
            }
        }

        ShotTools {
            id: tools
            board: root
            visible: root.chosen && !mouse.dragging && !root.mark
        }
    }
}

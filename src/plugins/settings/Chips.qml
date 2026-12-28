// SPDX-License-Identifier: GPL-3.0-or-later
// Words to pick, as many as fit on a line. Those that move can be dragged to
// another place among them, or moved with the arrow keys.

import QtQuick
import Quickshell
import qs.common
import qs.config

Item {
    id: root

    property var words: []              // each { key, title, chosen } and maybe moves; those come first
    property bool removable: false
    signal picked(key: string)
    signal ordered(keys: var)

    readonly property var _movable: words.filter(w => w.moves).map(w => w.key)
    readonly property var _others: words.filter(w => !w.moves).map(w => w.key)
    property var _order: null           // while one is dragged

    readonly property var _widths: {
        const all = {};
        for (let i = 0; i < chips.count; i++) {
            const chip = chips.itemAt(i);
            if (chip)
                all[chip.modelData] = chip.width;
        }
        return all;
    }
    readonly property int _gap: Config.px(7)
    readonly property int _tall: Config.px(32)
    readonly property var _made: _arranged([...(_order ?? _movable), ..._others])
    function _arranged(keys) {
        const places = {};
        let x = 0, y = 0;
        for (const key of keys) {
            const across = _widths[key] ?? 0;
            if (x > 0 && x + across > width) {
                x = 0;
                y += _tall + _gap;
            }
            places[key] = { x, y };
            x += across + _gap;
        }
        return { places, height: keys.length > 0 ? y + _tall : 0 };
    }

    // the order in which its place is nearest to where it is held
    function _drag(key, x, y) {
        const rest = (_order ?? _movable).filter(k => k !== key);
        let least = Infinity, best = null;
        for (let i = 0; i <= rest.length; i++) {
            const order = [...rest.slice(0, i), key, ...rest.slice(i)];
            const place = _arranged([...order, ..._others]).places[key];
            const away = Math.hypot(place.x - x, place.y - y);
            if (away < least) {
                least = away;
                best = order;
            }
        }
        _order = best;
    }
    function _drop() {
        const order = _order;
        if (order && order.join("\n") !== _movable.join("\n"))
            ordered(order);
        _order = null;
    }
    function _nudge(key, by) {
        const order = [..._movable];
        const at = order.indexOf(key);
        if (at < 0 || order[at + by] === undefined)
            return;
        order[at] = order[at + by];
        order[at + by] = key;
        ordered(order);
    }

    implicitHeight: _made.height

    Repeater {
        id: chips
        model: ScriptModel { values: root.words.map(w => w.key) }
        Item {
            id: chip
            required property string modelData
            readonly property var word: root.words.find(w => w.key === modelData) ?? { title: "", chosen: false }
            readonly property bool moves: word.moves ?? false
            readonly property var place: root._made.places[modelData] ?? { x: 0, y: 0 }
            readonly property color ink: word.chosen ? Config.theme.background : Config.theme.text
            property bool ready: false
            property bool lifted: false
            property point held
            Component.onCompleted: Qt.callLater(() => ready = true)

            x: along.value
            y: down.value
            z: lifted ? 2 : along.running || down.running ? 1 : 0
            width: Math.min(root.width, inside.width + Config.px(26))
            height: root._tall
            scale: lifted ? 1.06 : 1
            Behavior on scale { NumberAnimation { duration: 120 } }
            activeFocusOnTab: true
            Keys.onSpacePressed: root.picked(modelData)
            Keys.onReturnPressed: root.picked(modelData)
            Keys.onLeftPressed: root._nudge(modelData, -1)
            Keys.onRightPressed: root._nudge(modelData, 1)

            component Follow: Spring {
                still: !chip.ready || chip.lifted || Config.bar.animation === "none"
                damping: 0.85
            }
            Follow {
                id: along
                target: chip.lifted ? chip.held.x : chip.place.x
            }
            Follow {
                id: down
                target: chip.lifted ? chip.held.y : chip.place.y
            }

            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: chip.word.chosen ? Config.theme.accent
                    : chip.lifted ? Qt.tint(Qt.alpha(Config.theme.background, 1), Qt.alpha(Config.theme.text, 0.25))
                    : Qt.alpha(Config.theme.text, mouse.containsMouse ? 0.2 : 0.1)
                border.color: Config.theme.text
                border.width: chip.activeFocus ? 2 : 0
                opacity: chip.lifted ? 0.92 : 1
            }
            Row {
                id: inside
                x: Config.px(chip.moves ? 9 : 13)
                anchors.verticalCenter: parent.verticalCenter
                spacing: Config.px(6)
                Icon {
                    visible: chip.moves
                    name: "drag_indicator"
                    color: chip.ink
                    opacity: 0.6
                    font.pixelSize: Config.px(16)
                }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, root.width - Config.px(80))
                    text: chip.word.title
                    color: chip.ink
                    elide: Text.ElideRight
                    font.pixelSize: Config.px(13)
                }
                Icon {
                    visible: root.removable
                    name: "close"
                    color: chip.ink
                    font.pixelSize: Config.px(16)
                }
            }

            MouseArea {
                id: mouse
                property point start
                anchors.fill: parent
                hoverEnabled: true
                preventStealing: chip.moves
                cursorShape: chip.lifted ? Qt.ClosedHandCursor : Qt.ArrowCursor
                onPressed: event => {
                    start = Qt.point(event.x, event.y);
                    if (chip.moves)
                        chip.forceActiveFocus(Qt.MouseFocusReason);
                }
                onPositionChanged: event => {
                    if (!pressed || !chip.moves)
                        return;
                    const at = mapToItem(root, event.x, event.y);
                    if (!chip.lifted && Math.abs(event.x - start.x) + Math.abs(event.y - start.y) <= Config.px(6))
                        return;
                    chip.held = Qt.point(at.x - start.x, at.y - start.y);
                    chip.lifted = true;
                    root._drag(chip.modelData, chip.held.x, chip.held.y);
                }
                onReleased: {
                    if (chip.lifted)
                        root._drop();
                    else if (containsMouse)
                        root.picked(chip.modelData);
                    chip.lifted = false;
                }
                onCanceled: {
                    chip.lifted = false;
                    root._order = null;
                }
            }
        }
    }
}

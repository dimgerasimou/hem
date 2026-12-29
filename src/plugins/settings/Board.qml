// SPDX-License-Identifier: GPL-3.0-or-later
// Places with things in them, to drag around. What isn't used is in the last one.

import QtQuick
import Quickshell
import qs.common
import qs.config
import "arrange.js" as Arrange

Rectangle {
    id: root

    required property var places        // each { key, entries }
    required property var all           // the names of everything there is
    required property var itemOf        // a name to { name, title, icon }
    property var titleOf: key => Files.nice(key)
    property string chosen
    signal picked(name: string)
    signal saved(places: var)
    signal added(name: string)          // an item of the user's own

    // how it moves, from arrange.js
    property var target: Arrange.target
    property var moved: Arrange.moved
    property var toOther: Arrange.toOther

    // a thing that is there twice gets a number after a line break
    readonly property var lists: {
        const seen = {};
        const keyed = name => {
            seen[name] = (seen[name] ?? 0) + 1;
            return seen[name] > 1 ? `${name}\n${seen[name]}` : name;
        };
        return places.map(({ key, entries }) => ({ key, entries: entries.map(e => Array.isArray(e) ? e.map(keyed) : keyed(e)) }));
    }
    function nameOf(key) {
        return key.split("\n")[0];
    }
    // as they are in the file
    function plain(entries) {
        return entries.map(e => Array.isArray(e) ? e.map(nameOf) : nameOf(e));
    }
    function withRest(lists) {
        const used = [].concat(...lists.map(p => [].concat(...p.entries)));
        return [...lists, { key: "", entries: all.filter(name => !used.includes(name)) }];
    }

    // while one is dragged: { name, x, y, dx, dy, lists }
    property var drag: null
    readonly property var shown: withRest(drag?.lists ?? lists)
    readonly property var made: Arrange.layout(shown, widthOf, size)
    readonly property var size: ({
        width: board.width - board.names,
        chip: Config.px(34),
        gap: Config.px(10),
        inner: Config.px(4),
        pad: Config.px(4),
        edge: Config.px(7),
        room: Config.px(8)
    })

    function widthOf(key) {
        return Math.ceil(letters.advanceWidth(itemOf(nameOf(key)).title)) + Config.px(50);
    }
    FontMetrics {
        id: letters
        font.family: Config.hem.font
        font.pixelSize: Config.px(13)
        font.weight: Font.DemiBold
    }

    function dragTo(name, x, y, dx, dy) {
        const to = target(made, x - board.names, y, name, size);
        const lists = to ? moved(shown.filter(p => p.key !== ""), name, to) : drag?.lists ?? root.lists;
        drag = { name, x: x - dx, y: y - dy, lists };
    }
    function drop() {
        saved(drag.lists);
        drag = null;
    }

    height: board.height + Config.px(24)
    radius: Config.px(16)
    color: Qt.alpha(Config.theme.text, 0.06)

    Item {
        id: board
        readonly property int names: Config.px(78)      // for those of the places
        x: Config.px(16)
        y: Config.px(12)
        width: parent.width - 2 * x
        height: root.made.height + Config.px(46)
        property bool ready: false
        Component.onCompleted: Qt.callLater(() => ready = true)

        Repeater {
            model: root.made.zones
            Item {
                id: place
                required property var modelData
                y: modelData.y
                width: board.width
                height: modelData.height
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: place.modelData.key === "" ? "Not used" : root.titleOf(place.modelData.key)
                    opacity: 0.65
                    font.pixelSize: Config.px(13)
                }
                Rectangle {
                    x: board.names
                    width: root.size.width
                    height: parent.height
                    radius: Config.px(16)
                    color: place.modelData.key === "" ? "transparent" : Qt.alpha(Config.theme.text, 0.07)
                    border.color: Qt.alpha(Config.theme.text, 0.12)
                    border.width: place.modelData.key === "" ? 1 : 0
                }
            }
        }
        Repeater {
            model: root.made.groups
            Rectangle {
                required property var modelData
                x: board.names + modelData.x
                y: modelData.y
                width: modelData.width
                height: modelData.height
                radius: height / 2
                // flat where it goes on in the next line
                topLeftRadius: modelData.wentOn ? Config.px(6) : radius
                bottomLeftRadius: topLeftRadius
                topRightRadius: modelData.goesOn ? Config.px(6) : radius
                bottomRightRadius: topRightRadius
                color: Qt.alpha(Config.theme.text, 0.12)
            }
        }

        // where the dragged one would land
        Rectangle {
            readonly property var at: root.drag ? root.made.chips.find(c => c.name === root.drag.name) : null
            visible: at !== null
            x: board.names + (at?.x ?? 0)
            y: at?.y ?? 0
            width: at?.width ?? 0
            height: root.size.chip
            radius: height / 2
            color: Qt.alpha(Config.theme.accent, 0.2)
            border.color: Config.theme.accent
            border.width: 2
        }

        Repeater {
            model: ScriptModel {
                values: [].concat(...root.withRest(root.lists).map(p => [].concat(...p.entries))).sort()
            }
            BoardChip {
                required property string modelData
                readonly property var place: root.made.chips.find(c => c.name === modelData)
                readonly property bool held: root.drag?.name === modelData
                item: root.itemOf(root.nameOf(modelData))
                chosen: item.name === root.chosen
                used: place?.zone !== ""
                lifted: held
                still: held || !board.ready || Config.bar.animation === "none"
                toX: held ? root.drag.x : board.names + (place?.x ?? 0)
                toY: held ? root.drag.y : place?.y ?? 0
                width: place?.width ?? 0
                height: root.size.chip
                onPicked: root.picked(item.name)
                onMoved: (x, y, dx, dy) => root.dragTo(modelData, x, y, dx, dy)
                onDropped: if (root.drag) root.drop()
                onCanceled: root.drag = null
                Keys.onLeftPressed: root.saved(Arrange.nudged(root.lists, modelData, -1))
                Keys.onRightPressed: root.saved(Arrange.nudged(root.lists, modelData, 1))
                Keys.onUpPressed: root.saved(root.toOther(root.shown, modelData, -1))
                Keys.onDownPressed: root.saved(root.toOther(root.shown, modelData, 1))
                Keys.onDeletePressed: root.saved(root.moved(root.lists, modelData, { zone: "" }))
            }
        }

        SettingsField {
            x: board.names
            y: parent.height - height
            width: Math.min(root.size.width, Config.px(280))
            icon: "add"
            hint: "Name of an item of your own"
            onAccepted: text => {
                if (text !== "") {
                    root.added(text);
                    clear();
                }
            }
        }
    }
}

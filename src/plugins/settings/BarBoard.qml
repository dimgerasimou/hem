// SPDX-License-Identifier: GPL-3.0-or-later
// The top of the page of the bar: its style as pictures, and its items to drag
// around.

import QtQuick
import Quickshell
import qs.common
import qs.config
import "arrange.js" as Arrange

Column {
    id: root

    required property var file          // that of the bar
    property string chosen: "clock"     // the item whose options show below
    readonly property string style: file.values.style

    spacing: Config.px(8)

    // ---- the style

    Grid {
        id: styles
        readonly property var all: root.file.schema.properties.style.enum
        columns: Math.min(all.length, Math.floor((width + spacing) / (Config.px(110) + spacing)))
        width: parent.width
        spacing: Config.px(10)

        Repeater {
            model: styles.all
            StylePicture {
                required property string modelData
                width: Math.floor((styles.width - (styles.columns - 1) * styles.spacing) / styles.columns)
                name: modelData
                edge: root.file.values.position
                chosen: modelData === root.style
                onClicked: Files.set({ file: root.file, path: ["style"], schema: root.file.schema.properties.style }, modelData)
            }
        }
    }

    Item {
        width: parent.width
        height: Config.px(8)
    }
    Label { text: "What is on it" }
    Label {
        width: parent.width
        text: "Drag to move, and drop one on another to join them. Click one to see its options."
        wrapMode: Text.Wrap
        opacity: 0.65
        font.pixelSize: Config.px(13)
        font.weight: Font.Medium
    }

    // ---- the items

    // an item that is there twice gets a number after a line break
    readonly property var lists: {
        const seen = {};
        const keyed = name => {
            seen[name] = (seen[name] ?? 0) + 1;
            return seen[name] > 1 ? `${name}\n${seen[name]}` : name;
        };
        const style = file.schema.properties[root.style].properties;
        return ["left", "items", "center", "right"].filter(key => style[key]).map(key => ({
            key,
            entries: Array.from(file.values[root.style][key]).map(e => Array.isArray(e) ? e.map(keyed) : keyed(e))
        }));
    }
    function nameOf(key) {
        return key.split("\n")[0];
    }
    function withRest(lists) {
        const used = [].concat(...lists.map(p => [].concat(...p.entries)));
        return [...lists, { key: "", entries: Files.items.map(i => i.name).filter(name => !used.includes(name)) }];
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
        return Math.ceil(letters.advanceWidth(Files.item(nameOf(key)).title)) + Config.px(50);
    }
    FontMetrics {
        id: letters
        font.family: Config.hem.font
        font.pixelSize: Config.px(13)
        font.weight: Font.DemiBold
    }

    function save(next) {
        const properties = file.schema.properties[style].properties;
        const plain = entries => entries.map(e => Array.isArray(e) ? e.map(nameOf) : nameOf(e));
        Files.setAll(next.filter(p => p.key !== "")
            .filter(p => JSON.stringify(p.entries) !== JSON.stringify(lists.find(l => l.key === p.key).entries))
            .map(p => ({ option: { file, path: [style, p.key], schema: properties[p.key] }, value: plain(p.entries) })));
    }
    function dragTo(name, x, y, dx, dy) {
        const to = Arrange.target(made, x - board.names, y, name, size);
        const lists = to ? Arrange.moved(shown.filter(p => p.key !== ""), name, to) : drag?.lists ?? root.lists;
        drag = { name, x: x - dx, y: y - dy, lists };
    }
    function drop() {
        save(drag.lists);
        drag = null;
    }
    function toOther(name, by) {
        const at = shown.findIndex(p => [].concat(...p.entries).includes(name)) + by;
        if (shown[at])
            save(Arrange.moved(lists, name, { zone: shown[at].key, i: -1 }));
    }

    Rectangle {
        width: parent.width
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
                        text: place.modelData.key === "" ? "Not used" : place.modelData.key === "items" ? "On it" : Files.nice(place.modelData.key)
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
                BarChip {
                    required property string modelData
                    readonly property var place: root.made.chips.find(c => c.name === modelData)
                    readonly property bool held: root.drag?.name === modelData
                    item: Files.item(root.nameOf(modelData))
                    chosen: item.name === root.chosen
                    used: place?.zone !== ""
                    lifted: held
                    still: held || !board.ready || Config.bar.animation === "none"
                    toX: held ? root.drag.x : board.names + (place?.x ?? 0)
                    toY: held ? root.drag.y : place?.y ?? 0
                    width: place?.width ?? 0
                    height: root.size.chip
                    onPicked: root.chosen = item.name
                    onMoved: (x, y, dx, dy) => root.dragTo(modelData, x, y, dx, dy)
                    onDropped: if (root.drag) root.drop()
                    onCanceled: root.drag = null
                    Keys.onLeftPressed: root.save(Arrange.nudged(root.lists, modelData, -1))
                    Keys.onRightPressed: root.save(Arrange.nudged(root.lists, modelData, 1))
                    Keys.onUpPressed: root.toOther(modelData, -1)
                    Keys.onDownPressed: root.toOther(modelData, 1)
                    Keys.onDeletePressed: root.save(Arrange.moved(root.lists, modelData, { zone: "" }))
                }
            }

            SettingsField {
                x: board.names
                y: parent.height - height
                width: Math.min(root.size.width, Config.px(280))
                icon: "add"
                hint: "Name of an item of your own"
                onAccepted: text => {
                    if (text === "" || root.file.values.custom[text])
                        return;
                    Files.change({ file: root.file, path: ["custom", text, "command"] }, "");
                    root.chosen = `custom.${text}`;
                    clear();
                }
            }
        }
    }

    // takes an item of the user's own out of every style too
    function remove(name) {
        const changes = [{ option: { file, path: ["custom", name.slice(7)] } }];
        for (const [style, section] of Object.entries(file.schema.properties)) {
            for (const key of ["left", "items", "center", "right"]) {
                const entries = section.properties?.[key] && file.values[style][key];
                if (!entries || !JSON.stringify(entries).includes(JSON.stringify(name)))
                    continue;
                changes.push({
                    option: { file, path: [style, key], schema: section.properties[key] },
                    value: Arrange.moved([{ key, entries: Array.from(entries) }], name, { zone: "" })[0].entries
                });
            }
        }
        chosen = "clock";
        Files.setAll(changes);
    }
}

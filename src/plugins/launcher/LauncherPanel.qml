// SPDX-License-Identifier: GPL-3.0-or-later
// The launcher: a line to type in, and what fits it.

import QtQuick
import qs.common
import qs.config
import qs.panels
import qs.plugins

FocusScope {
    id: root

    property bool open: false
    signal done()                       // closes it

    readonly property var source: Launch.source
    readonly property var entries: open ? source.find(field.text) : _last
    property var _last: []              // stays while it closes
    property int at: 0
    readonly property var chosen: entries[at] ?? null
    property var asking: null           // the entry that waits for a second press

    // how the choice moves, for Highlight
    readonly property string animation: Plugins.options.launcher.animation
    property bool moved: false
    property bool forward: true
    readonly property bool still: !moved || animation === "none"
    readonly property bool fluid: animation === "fluid"
    readonly property bool fades: animation === "fade"

    readonly property bool grid: source.layout === "grid" || source.layout === "symbols"
    readonly property int across: Config.px(Plugins.options.launcher.width)
    readonly property int row: Config.px(46)
    readonly property int most: Plugins.options.launcher.rows * row
    readonly property int highest: field.height + spacing + most + spacing + clear.height
    readonly property int spacing: Config.px(12)

    implicitWidth: across
    readonly property int below: field.height + spacing + (entries.length === 0 ? 0 : (grid ? tiles : list).height + spacing)
    implicitHeight: below + (name.visible ? name.height : clear.visible ? clear.height : -spacing)

    function reset() {
        field.text = "";
        first();
    }

    function first() {
        moved = false;
        at = 0;
        asking = null;
        clear.asking = false;
        (grid ? tiles : list).positionViewAtBeginning();
    }

    onOpenChanged: {
        if (open)
            return;
        _last = entries;
        source.close?.();
    }
    onSourceChanged: reset()
    // fewer than before, after one was removed
    onEntriesChanged: if (at >= entries.length) at = Math.max(0, entries.length - 1)

    function select(index) {
        if (index === at || index < 0 || index >= entries.length)
            return;
        forward = index > at;
        moved = true;
        asking = null;
        clear.asking = false;
        at = index;
    }

    function move(by) {
        const count = entries.length;
        if (count === 0)
            return;
        // over the end only one by one
        select(Math.abs(by) === 1 ? (at + by + count) % count : Math.max(0, Math.min(count - 1, at + by)));
        (grid ? tiles : list).show(at);
    }

    function choose(entry) {
        if (!entry)
            return;
        if (entry.question && asking?.key !== entry.key) {
            asking = entry;
            return;
        }
        if (entry.key !== "")
            Launch.learn(entry.key);
        entry.run();
        done();
    }

    function press(event) {
        const control = event.modifiers & Qt.ControlModifier;
        if (control && event.modifiers & Qt.ShiftModifier && event.key === Qt.Key_Delete && clear.visible) {
            clear.press();
            event.accepted = true;
            return;
        }
        const key = control ? { [Qt.Key_J]: Qt.Key_Down, [Qt.Key_N]: Qt.Key_Down, [Qt.Key_K]: Qt.Key_Up,
            [Qt.Key_P]: Qt.Key_Up }[event.key] : event.key;
        const line = grid ? tiles.columns : 1;
        switch (key) {
        case Qt.Key_Down:
            move(grid ? Math.min(line, entries.length - 1 - at) : 1);
            break;
        case Qt.Key_Up:
            move(grid ? (at >= line ? -line : 0) : -1);
            break;
        case Qt.Key_Left:
        case Qt.Key_Right:
            if (!grid)
                return;
            move(key === Qt.Key_Left ? -1 : 1);
            break;
        case Qt.Key_PageDown:
            move(line * (grid ? 3 : Plugins.options.launcher.rows));
            break;
        case Qt.Key_PageUp:
            move(-line * (grid ? 3 : Plugins.options.launcher.rows));
            break;
        case Qt.Key_Tab:
            Launch.next(1);
            break;
        case Qt.Key_Backtab:
            Launch.next(-1);
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            if (!event.isAutoRepeat)
                choose(chosen);
            break;
        case Qt.Key_Delete:
            if (!(event.modifiers & Qt.ShiftModifier) || !chosen?.remove)
                return;
            chosen.remove();
            break;
        default:
            return;
        }
        event.accepted = true;
    }

    Icon {
        id: icon
        x: Config.px(10)
        width: Config.px(24)
        height: field.height
        name: root.source.icon
        opacity: 0.7
        font.pixelSize: Config.px(22)
    }
    TextInput {
        id: field
        focus: true
        x: icon.x + icon.width + Config.px(12)
        width: sections.x - x - Config.px(8)
        height: Config.px(36)
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        color: Config.theme.text
        selectionColor: Config.theme.accent
        selectedTextColor: Config.theme.background
        font.family: Config.hem.font
        font.pixelSize: Config.px(17)
        font.weight: Font.DemiBold
        onTextChanged: root.first()
        Keys.onPressed: event => root.press(event)

        Label {
            visible: field.text === ""
            width: parent.width
            height: parent.height
            verticalAlignment: Text.AlignVCenter
            text: root.source.hint
            elide: Text.ElideRight
            opacity: 0.5
            font.pixelSize: field.font.pixelSize
        }
    }
    Row {
        id: sections
        visible: Launch.sections.includes(Launch.section) && Launch.sections.length > 1
        x: visible ? root.across - width : root.across
        Repeater {
            model: Launch.sections
            MouseArea {
                id: button
                required property string modelData
                readonly property bool chosen: Launch.section === modelData
                width: Config.px(36)
                height: width
                hoverEnabled: true
                onClicked: Launch.show(modelData)
                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: Qt.alpha(Config.theme.text, button.chosen ? 0.16 : button.containsMouse ? 0.08 : 0)
                    Behavior on color { ColorAnimation { duration: 150 } }
                }
                Icon {
                    anchors.fill: parent
                    name: button.modelData === "apps" ? "apps" : Launch.all[button.modelData].icon
                    opacity: button.chosen ? 1 : 0.6
                    font.pixelSize: Config.px(20)
                }
            }
        }
    }

    EntryList {
        id: list
        visible: !root.grid
        launcher: root
        y: field.height + root.spacing
        width: root.across
        row: root.source.layout === "tall" ? Config.px(60) : root.row
        height: Math.min(count * row, Math.floor(root.most / row) * row)
    }
    EntryGrid {
        id: tiles
        visible: root.grid
        launcher: root
        y: field.height + root.spacing
        width: root.across
        height: Math.min(contentHeight, Math.floor(root.most / cellHeight) * cellHeight)
    }

    PanelButton {
        id: clear
        property bool asking: false
        function press() {
            if (asking)
                root.source.clear();
            asking = !asking;
        }
        visible: !!root.source.clearable && root.entries.length > 0
        x: root.across - width
        y: root.below
        implicitHeight: Config.px(32)
        icon: "delete_sweep"
        text: asking ? "Sure?" : "Clear all"
        onClicked: press()
    }

    // the name of a symbol, or that there is nothing
    Label {
        id: name
        readonly property bool symbol: root.source.layout === "symbols" && root.chosen !== null
        visible: text !== ""
        x: Config.px(12)
        y: root.below
        width: root.across - 2 * x
        height: Config.px(20)
        text: symbol ? root.chosen.title : root.entries.length > 0 ? ""
            : field.text !== "" ? "Nothing found" : root.source.empty ?? ""
        elide: Text.ElideRight
        opacity: 0.7
        font.pixelSize: Config.px(14)
    }
}

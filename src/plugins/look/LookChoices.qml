// SPDX-License-Identifier: GPL-3.0-or-later
// The wallpaper, the theme and its accent, chosen by how they look.

import QtQuick
import Quickshell.Widgets
import qs.common
import qs.config
import qs.panels
import qs.plugins

Column {
    id: choices

    property int across: Config.px(620)
    property bool inPage: false         // of the settings window, not in the panel
    readonly property var options: Plugins.options.look

    // some have two names, such as peach and orange
    readonly property var accents: Look.accents.filter((a, i, all) => a.name === Look.accent
        || a.color !== all.find(b => b.name === Look.accent)?.color && all.findIndex(b => b.color === a.color) === i)
        .sort((a, b) => hue(a) - hue(b))
    function hue(accent) {
        const color = Qt.color(accent.color);
        return (color.hsvHue + 0.05) % 1;       // so red comes first
    }
    function capital(text) {
        return text.charAt(0).toUpperCase() + text.slice(1).replace(/[-_]/g, " ");
    }

    function file(path) {
        return !path ? "" : "file://" + path.split("/").map(encodeURIComponent).join("/");
    }

    spacing: Config.px(12)

    // ---- the search

    readonly property var words: plain(search.text).split(/\s+/).filter(w => w)
    function plain(text) {
        return text.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();     // é is found with e
    }
    function found(...names) {
        const text = plain(names.join(" "));
        return words.every(w => text.includes(w));
    }
    // the first one found is what Enter takes
    function showFound() {
        begin();
        const first = ["wallpapers", "themes"].find(name => parts[name].count > 0);
        keys = words.length > 0 && first !== undefined;
        part = "";
        if (keys)
            go(first, 0);
    }

    function reset() {
        search.text = "";
        part = "";
        keys = false;
        fresh = true;
        Look.read();
        begin();
    }

    // begins at the ones in use, also once loom has told them
    property bool fresh: true
    function begin() {
        const at = words.length > 0 ? 0 : undefined;
        wallpapers.begin(at);
        themes.begin(at);
    }
    Connections {
        target: Look
        function onWallpapersChanged() {
            if (choices.fresh)
                Qt.callLater(choices.begin);
            choices.fresh = false;
        }
        function onModeChanged() {
            choices.fresh = true;
            Qt.callLater(choices.begin);
        }
    }

    // ---- the keys

    readonly property var parts: ({
        mode: { count: 2, lines: 1, used: Look.mode === "dark" ? 0 : 1, pick: i => Look.setMode(["dark", "light"][i]) },
        wallpapers: { count: wallpapers.count, lines: wallpapers.lines, used: wallpapers.used, pick: i => wallpapers.pick(i) },
        themes: { count: themes.count, lines: themes.lines, used: themes.used, pick: i => themes.pick(i) },
        accents: { count: accents.length, lines: 1, used: accents.findIndex(a => a.name === Look.accent),
            pick: i => Look.setAccent(accents[i].name) }
    })
    property string part: ""            // which the keys are in; none until one is pressed
    property int at: 0
    property bool keys: false           // used last, not the mouse
    readonly property string active: keys ? part : ""

    // the part the keys are in stands out
    component Shade: NumberAnimation { duration: Config.bar.animation === "none" ? 0 : 150 }
    function shade(name) {
        return active === "" || active === name ? 1 : 0.4;
    }
    HoverHandler {
        property point before
        onPointChanged: {
            const now = point.scenePosition;
            if (now.x !== before.x || now.y !== before.y)
                choices.keys = false;
            before = now;
        }
    }

    function go(to, index) {
        part = to;
        at = Math.max(0, Math.min(parts[to].count - 1, index));
        if (to === "wallpapers")
            wallpapers.show(at);
        else if (to === "themes")
            themes.show(at);
    }
    function jump(by) {
        const there = Object.keys(parts).filter(name => parts[name].count > 0);
        if (inPage && there[there.indexOf(part) + by] === undefined)
            return false;
        const to = there[(there.indexOf(part) + by + there.length) % there.length];
        go(to, parts[to].used);
        return true;
    }
    activeFocusOnTab: inPage
    onActiveFocusChanged: {
        if (!inPage)
            return;
        keys = activeFocus;
        if (activeFocus)
            go("mode", parts.mode.used);
    }

    Keys.onPressed: event => press(event)
    function press(event) {
        const arrows = [Qt.Key_Left, Qt.Key_Right, Qt.Key_Up, Qt.Key_Down];
        const forward = event.key === Qt.Key_Tab;
        if (part === "" && (forward || arrows.includes(event.key))) {
            const first = parts.wallpapers.count > 0 ? "wallpapers" : "mode";
            go(first, parts[first].used);
        } else if (forward || event.key === Qt.Key_Backtab) {
            if (!jump(forward ? 1 : -1))
                return;
        } else if (arrows.includes(event.key)) {
            const here = parts[part];
            const line = at % here.lines;
            if (event.key === Qt.Key_Left && at >= here.lines)
                go(part, at - here.lines);
            else if (event.key === Qt.Key_Right && Math.floor(at / here.lines) < Math.floor((here.count - 1) / here.lines))
                go(part, at + here.lines);
            else if (event.key === Qt.Key_Up)
                line > 0 ? go(part, at - 1) : jump(-1);
            else if (event.key === Qt.Key_Down)
                line < here.lines - 1 && at < here.count - 1 ? go(part, at + 1) : jump(1);
        } else if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key) && part !== "") {
            if (!event.isAutoRepeat && parts[part].count > 0)
                parts[part].pick(at);
        } else if (event.text > " " && event.text !== "\x7f" && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
            search.take(event.text);
            event.accepted = true;
            return;
        } else {
            return;
        }
        keys = true;
        event.accepted = true;
    }

    // ---- what it shows

    Item {
        width: choices.across
        height: Config.px(38)
        Label {
            visible: !choices.inPage
            anchors.verticalCenter: parent.verticalCenter
            x: Config.px(4)
            text: "Look"
            font.pixelSize: Config.px(16)
        }
        LookSearch {
            id: search
            visible: Look.themes.length > 0
            x: choices.inPage ? parent.width - width : Config.px(64)
            width: choices.inPage ? Config.px(260) : parent.width - x - Config.px(232)
            choices: choices
            onTextChanged: Qt.callLater(choices.showFound)
        }
        PanelSwitch {
            visible: Look.themes.length > 0
            x: choices.inPage ? 0 : parent.width - width
            width: Config.px(220)
            implicitHeight: Config.px(38)
            choices: [{ key: "dark", icon: "dark_mode", title: "Dark" }, { key: "light", icon: "light_mode", title: "Light" }]
            chosen: Look.mode
            opacity: choices.shade("mode")
            Behavior on opacity { Shade {} }
            focused: choices.active === "mode" ? choices.at : -1
            onPicked: mode => Look.setMode(mode)
        }
    }

    LookGrid {
        id: wallpapers
        visible: count > 0
        width: choices.across
        inPage: choices.inPage
        entries: Look.wallpapers.filter(w => choices.found(w.name))
        columns: 3
        rows: choices.options.wallpaper_rows
        tileHeight: Math.round(tileWidth * 9 / 16)
        used: entries.findIndex(w => w.path === Look.wallpaper)
        opacity: choices.shade("wallpapers")
        Behavior on opacity { Shade {} }
        keys: choices.keys
        focused: choices.active === "wallpapers" ? choices.at : -1
        onPicked: index => Look.setWallpaper(entries[index].path)

        delegate: LookTile {
            id: wallpaper
            grid: wallpapers
            ClippingRectangle {
                anchors.fill: parent
                radius: wallpapers.corner
                color: Qt.alpha(Config.theme.text, 0.1)

                Image {
                    id: picture
                    anchors.fill: parent
                    source: choices.file(wallpaper.entry?.path)
                    sourceSize: Qt.size(2 * wallpapers.tileWidth, 2 * wallpapers.tileHeight)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    opacity: status === Image.Ready ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                }
                Rectangle {
                    y: parent.height - height
                    width: parent.width
                    height: Config.px(26)
                    color: Qt.alpha(Config.theme.background, 0.8)
                    opacity: wallpaper.pointed ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 150 } }
                    Label {
                        anchors.fill: parent
                        anchors.leftMargin: Config.px(10)
                        anchors.rightMargin: Config.px(10)
                        verticalAlignment: Text.AlignVCenter
                        text: wallpaper.entry?.name.replace(/\.\w+$/, "") ?? ""
                        elide: Text.ElideMiddle
                        font.pixelSize: Config.px(12)
                    }
                }
            }
        }
    }

    LookGrid {
        id: themes
        visible: count > 0
        width: choices.across
        inPage: choices.inPage
        entries: Look.variants.filter(v => choices.found(v.name, v.title))
        columns: 3
        rows: choices.options.theme_rows
        tileHeight: Config.px(78)
        used: entries.indexOf(Look.variants[Look.variant])
        opacity: choices.shade("themes")
        Behavior on opacity { Shade {} }
        keys: choices.keys
        focused: choices.active === "themes" ? choices.at : -1
        onPicked: index => Look.setVariant(entries[index])

        delegate: LookTile {
            id: theme
            grid: themes
            readonly property var colors: entry?.colors ?? null
            readonly property color ink: colors?.fg ?? Config.theme.text

            ClippingRectangle {
                anchors.fill: parent
                radius: themes.corner
                color: theme.colors?.bg ?? Config.theme.background

                Image {
                    anchors.fill: parent
                    visible: theme.colors === null
                    source: visible ? choices.file(Look.wallpaper) : ""
                    sourceSize: Qt.size(2 * wallpapers.tileWidth, 2 * wallpapers.tileHeight)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    opacity: 0.4
                }
                Label {
                    id: name
                    x: Config.px(12)
                    y: Config.px(10)
                    width: parent.width - x - Config.px(theme.used ? 32 : 12)
                    text: choices.capital(theme.entry?.name || theme.entry?.title || "")
                    color: theme.ink
                    elide: Text.ElideRight
                    font.pixelSize: Config.px(14)
                }
                Label {
                    x: name.x
                    y: Config.px(29)
                    width: parent.width - 2 * x
                    text: theme.entry?.generated ? "From its colors" : theme.entry?.title ?? ""
                    color: theme.ink
                    opacity: 0.7
                    elide: Text.ElideRight
                    font.pixelSize: Config.px(11)
                }
                Row {
                    x: name.x
                    y: Config.px(54)
                    spacing: Config.px(4)
                    Repeater {
                        model: theme.colors ? ["red", "orange", "yellow", "green", "cyan", "blue", "purple", "pink"] : []
                        Rectangle {
                            required property string modelData
                            width: Config.px(11)
                            height: width
                            radius: width / 2
                            color: theme.colors?.[modelData] ?? "transparent"
                        }
                    }
                }
            }
        }
    }

    Label {
        visible: choices.words.length > 0 && wallpapers.count + themes.count === 0
        x: Config.px(4)
        text: "Nothing found"
        opacity: 0.65
        font.pixelSize: Config.px(14)
    }

    Row {
        visible: choices.accents.length > 0
        opacity: choices.shade("accents")
        Behavior on opacity { Shade {} }
        x: choices.inPage ? 0 : (parent.width - width) / 2
        Repeater {
            model: choices.accents.length
            MouseArea {
                id: dot
                required property int index
                readonly property var accent: choices.accents[index] ?? null
                readonly property bool used: accent?.name === Look.accent
                readonly property bool focused: choices.active === "accents" && choices.at === index
                width: Math.min(Config.px(40), choices.across / choices.accents.length)
                height: Config.px(36)
                hoverEnabled: true
                onClicked: Look.setAccent(accent.name)

                Rectangle {
                    anchors.centerIn: parent
                    width: Config.px(34)
                    height: width
                    radius: width / 2
                    color: "transparent"
                    border.color: dot.focused ? Config.theme.text : dot.accent?.color ?? "transparent"
                    border.width: themes.line
                    visible: scale > 0.7
                    scale: dot.used || dot.focused ? 1 : 0.7
                    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: Config.px(22)
                    height: width
                    radius: width / 2
                    color: dot.accent?.color ?? "transparent"
                    scale: dot.containsMouse && !dot.used && !choices.keys || dot.focused ? 1.2 : 1
                    Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                }
            }
        }
    }

    Row {
        visible: Look.problem !== ""
        spacing: Config.px(8)
        Icon {
            name: "warning"
            color: Config.theme.warning
            font.pixelSize: Config.px(18)
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, choices.across - Config.px(30))
            text: Look.problem
            color: Config.theme.warning
            elide: Text.ElideRight
            font.pixelSize: Config.px(13)
        }
    }
}

// SPDX-License-Identifier: GPL-3.0-or-later
// The options of one file, or those that were searched for.

import QtQuick
import Quickshell
import qs.common
import qs.config

Item {
    id: root

    required property string page
    required property string typed
    readonly property var now: Files.page(page)
    readonly property string maker: typed === "" && now ? Files.maker(now.file) : ""

    // each { key, title, about, options, clicks, closed }
    readonly property var sections: typed !== "" ? _found(Files.find(typed)) : now ? _sections(now.file) : []

    function _sections(file) {
        const options = Files.inside(file, [], file.schema);
        const parts = options.filter(o => Files.isSection(o));
        if (now.switches)
            return [_section("switches", "", "", Files.switches, false)];
        if (byHand.item instanceof BarBoard)
            return _bar(file, options, parts);
        if (byHand.item instanceof QuickBoard)
            return _quick(options);
        const own = Array.from(byHand.item?.sections ?? []).map(s =>
            _section(`own.${s.title}`, s.title, s.about ?? "", s.options, false));
        if (own.length + parts.length > 0 && byHand.item)
            own.push(_section(`rest.${file.name}`, "Options", "", options.filter(o => !Files.isSection(o)), false));
        return [
            ...(own.length > 0 ? own : [_section(file.name, "", "", options.filter(o => !Files.isSection(o)), false)]),
            ...parts.map(o => _section(`${file.name}.${o.path[0]}`, Files.nice(o.path[0]), o.schema.description ?? "",
                Files.inside(file, o.path, o.schema), parts.length > 5))
        ].filter(s => s.options.length > 0);
    }
    // under the board: the chosen item, the style, and the rest
    function _bar(file, options, parts) {
        const item = Files.item(byHand.item.chosen);
        const style = parts.find(o => o.path[0] === byHand.item.style);
        const shown = !item.section ? [] : [_section(`board.${item.name}`, item.title, item.section.schema.description ?? "",
            Files.inside(item.section.file, item.section.path, item.section.schema), false)];
        if (item.name.startsWith("custom."))
            shown.forEach(s => {
                [...s.options, ...s.clicks].forEach(o => o.inEntry = true);
                s.remove = () => _remove(item.name);
            });
        return [
            ...shown.filter(s => s.options.length + s.clicks.length > 0),
            _section(`board.${style.path[0]}`, `${Files.nice(style.path[0])} style`, "",
                Files.inside(file, style.path, style.schema).filter(o => o.schema.type !== "array"), false),
            _section("board", "The bar itself", "",
                options.filter(o => !Files.isSection(o) && o.path[0] !== "style" && o.path[0] !== "custom"), false)
        ];
    }
    // under the board: the chosen part, the rest, and where those of plugins show
    function _quick(options) {
        const part = Files.part(byHand.item.chosen);
        const isOwn = part.name.startsWith("custom.");
        const section = part.section;
        const inside = !section ? [] : Files.inside(section.file, section.path, section.schema);
        const chosen = _section(`quick.${part.name}`, part.title, part.description,
            [...(isOwn || part.plugin ? [Files.where(part.name, "Shows on")] : []), ...inside], false);
        if (isOwn) {
            inside.forEach(o => o.inEntry = true);
            chosen.remove = () => _remove(part.name);
        }
        return [
            chosen,
            _section("quick", "The panel itself", "", options.filter(o => o.path[0] === "width"), false),
            _section("where", "Where plugins show", "A plugin offers its part once, and you choose the bar, the quick settings or both.",
                Files.movable.map(name => Files.where(name, Files.parts.find(p => p.name === name)?.title ?? Files.item(name).title)), false)
        ].filter(s => s.options.length > 0 || s.about !== "");
    }
    function _remove(name) {
        byHand.item.chosen = root.page === "bar" ? "clock" : "wifi";
        Files.removeOwn(name);
    }
    function _section(key, title, about, options, closed) {
        return { key, title, about, closed,
            options: options.filter(o => !Files.isClick(o)), clicks: options.filter(o => Files.isClick(o)) };
    }
    function _found(options) {
        return Files.pages.map(p => {
            const found = options.filter(o => o.file === p.file).slice(0, 40);
            const key = `search.${p.name} ${found.map(o => o.path.join(".")).join(" ")}`;
            return { key, title: p.title, about: "", closed: false, options: found, clicks: [] };
        }).filter(s => s.options.length > 0);
    }
    readonly property int _count: sections.reduce((n, s) => n + s.options.length, 0)

    onPageChanged: scroller.jump(0)
    onTypedChanged: scroller.jump(0)

    readonly property Item focused: Window.activeFocusItem
    onFocusedChanged: {
        for (let i = focused; i; i = i.parent) {
            if (i === column) {
                scroller.show(focused);
                return;
            }
        }
    }

    Scroller {
        id: scroller
        anchors.fill: parent
        contentHeight: column.height + Config.px(56)

        Column {
            id: column
            y: Config.px(26)
            width: Math.min(Config.px(780), parent.width - Config.px(48))
            x: Math.round((parent.width - width) / 2)
            spacing: Config.px(8)

            Label {
                text: root.typed !== "" ? (root._count === 0 ? "Nothing found" : root._count === 1 ? "1 option" : `${root._count} options`)
                    : root.now?.title ?? ""
                font.pixelSize: Config.px(26)
                font.weight: Font.Bold
            }
            Label {
                visible: text !== ""
                width: parent.width
                text: root.typed !== "" ? "" : root.now?.about.split("\n")[0].replace(/`/g, "") ?? ""
                wrapMode: Text.Wrap
                opacity: 0.65
                bottomPadding: Config.px(10)
                font.pixelSize: Config.px(14)
                font.weight: Font.Medium
            }

            // mistakes in the file, or who else writes it
            Rectangle {
                id: notice
                readonly property var problems: root.typed === "" && root.now ? Config.describe(root.now.file) : []
                visible: problems.length > 0 || root.maker !== ""
                width: parent.width
                height: words.height + Config.px(24)
                radius: Config.px(16)
                color: Qt.alpha(problems.length > 0 ? Config.theme.error : Config.theme.accent, 0.18)
                Label {
                    id: words
                    x: Config.px(16)
                    y: Config.px(12)
                    width: parent.width - 2 * x
                    wrapMode: Text.Wrap
                    text: notice.problems.length === 0 ? `${root.maker} So it can't be changed here.`
                        : notice.problems.join("\n") + (root.now.file.broken ? "\nCorrect this in the file first. Until then nothing here can change it." : "")
                    font.pixelSize: Config.px(13)
                }
            }

            // what is at the top of the pages of the bar and the quick settings, or of a plugin with a NameSettings.qml
            Loader {
                id: byHand
                active: root.typed === "" && sourceComponent !== null
                visible: active
                width: parent.width
                enabled: !(root.now?.file.broken ?? false)
                opacity: enabled ? 1 : 0.5
                sourceComponent: root.page === "bar" ? board : root.page === "quick" ? quick : root.now?.plugin ? Files.ownPage(root.page) : null
            }
            Component {
                id: board
                BarBoard { file: Files.page("bar").file }
            }
            Component {
                id: quick
                QuickBoard { file: Files.page("quick").file }
            }
            Connections {
                target: byHand.item
                ignoreUnknownSignals: true
                function onDid(text, back) { Files.did(text, back); }
            }

            Repeater {
                model: ScriptModel {
                    values: root.sections
                    objectProp: "key"
                }
                SettingsSection {
                    required property var modelData
                    width: column.width
                    section: modelData
                    whole: root.typed !== ""
                    enabled: root.maker === "" && !(root.now?.file.broken ?? false) || root.typed !== ""
                }
            }
        }
    }
}

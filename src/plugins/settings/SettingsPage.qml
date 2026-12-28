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
        return [
            _section(file.name, "", "", options.filter(o => !Files.isSection(o)), false),
            ...parts.map(o => _section(`${file.name}.${o.path[0]}`, Files.nice(o.path[0]), o.schema.description ?? "",
                Files.inside(file, o.path, o.schema), parts.length > 5))
        ].filter(s => s.options.length > 0);
    }
    function _section(key, title, about, options, closed) {
        return { key, title, about, closed,
            options: options.filter(o => !Files.isClick(o)), clicks: options.filter(o => Files.isClick(o)) };
    }
    function _found(options) {
        return Files.pages.map(p => ({
            key: `search.${p.name}`, title: p.title, about: "", closed: false, clicks: [],
            options: options.filter(o => o.file === p.file).slice(0, 40)
        })).filter(s => s.options.length > 0);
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

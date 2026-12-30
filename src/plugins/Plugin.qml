// SPDX-License-Identifier: GPL-3.0-or-later
// What the Plugin.qml of a plugin is. Besides these it can hold anything that
// works by itself, such as windows.

import Quickshell

Scope {
    // What the plugin was made for: the version of what is in this file and of what else
    // plugins can use. It has to be a plain number, as hem reads it before it starts one.
    property int api: 0

    // items for the bar: "theme" is ThemeItem.qml next to Plugin.qml, a BarItem
    property list<string> items: []

    // Parts for the quick settings: { coffee: { icon: "coffee", title: "Coffee" } }.
    // With `text` or `on` a part is a tile, else a small button. A click calls run().
    // `panel` is one that it opens, and `description` is for the settings. While
    // `there` is false it isn't shown.
    property var quick: ({})

    // panels, with the items they open at: { timers: ["timer"] } is TimersPanel.qml,
    // a PanelContent, and `hem panel timers` opens it
    property var panels: ({})

    // { name: words => ... } is `hem name word word`; it returns an error, nothing,
    // or { answer } to print
    property var commands: ({})
    // What Tab adds after them in a terminal: { name: words => ["one", ["two", "what it is"]] }.
    // words are those before the cursor, without the name.
    property var completions: ({})

    // for the launcher, as launcher/Launch.qml describes them: what it finds along
    // with the programs, and what it shows first for what is typed
    property var entries: []
    property var find: typed => []

    // where the power profiles come from, and what changes the brightness
    property PluginProfiles profiles: null
    property PluginBrightness brightness: null

    // what `hem check` tells, if something doesn't work
    property string problem: ""
}

// SPDX-License-Identifier: GPL-3.0-or-later
// What the Plugin.qml of a plugin is. Besides these it can hold anything that
// works by itself, such as windows.

import Quickshell

Scope {
    // items for the bar: "theme" is ThemeItem.qml next to Plugin.qml, a BarItem
    property list<string> items: []

    // panels, with the items they open at: { look: ["theme"] } is LookPanel.qml,
    // a PanelContent, and `hem panel look` opens it
    property var panels: ({})

    // { name: words => ... } is `hem name word word`; it returns an error, nothing,
    // or { answer } to print
    property var commands: ({})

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

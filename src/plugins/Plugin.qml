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

    // what the launcher shows first for what is typed: entries as in Launch.qml
    property var find: typed => []
}

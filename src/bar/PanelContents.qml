// SPDX-License-Identifier: GPL-3.0-or-later
// One of the panels in src/panels or of a plugin, by its name. It is made when it first opens.

import QtQuick
import qs.config
import qs.launcher
import qs.panels
import qs.plugins

Loader {
    id: loader

    required property string name
    property bool open: false
    signal done()
    readonly property int edge: Config.px(16)
    readonly property size wanted: Qt.size((item?.implicitWidth ?? 0) + 2 * edge, (item?.implicitHeight ?? 0) + 2 * edge)

    function prepare() {
        active = true;
        item.reset();
        item.forceActiveFocus();
    }

    x: edge
    y: edge
    active: false
    sourceComponent: Plugins.panel(name) ?? ({ calendar: calendar, timers: timers, sound: sound, quick: quick, media: media, updates: updates, privacy: privacy,
        notifications: notifications, launcher: launcher })[name]

    Component { id: calendar; CalendarPanel {} }
    Component { id: timers; TimersPanel {} }
    Component { id: sound; SoundPanel {} }
    Component { id: quick; QuickPanel {} }
    Component { id: media; MediaPanel {} }
    Component { id: updates; UpdatesPanel {} }
    Component { id: privacy; PrivacyPanel {} }
    Component { id: notifications; NotificationsPanel {} }
    Component { id: launcher; LauncherContent {} }

    Binding {
        target: loader.item
        property: "open"
        value: loader.open
    }
    Connections {
        target: loader.item
        function onDone() { loader.done(); }
    }
}

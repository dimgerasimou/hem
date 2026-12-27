// SPDX-License-Identifier: GPL-3.0-or-later
// The notifications that came, by program. Several of one program are folded
// into the newest.

import QtQuick
import Quickshell
import qs.common
import qs.config
import qs.notifications
import qs.services

PanelContent {
    id: panel

    readonly property int across: Config.px(400)
    readonly property var programs: [...new Set(Notifications.entries.map(e => e.app))]
    property var unfolded: []

    function reset() {
        unfolded = [];
        list.contentY = 0;
        Notifications.see();
    }

    Item {
        width: panel.across
        height: Config.px(38)

        Label {
            x: Config.px(4)
            anchors.verticalCenter: parent.verticalCenter
            text: Notifications.entries.length === 0 ? "No notifications" : "Notifications"
            font.pixelSize: Config.px(16)
        }
        Row {
            anchors.right: parent.right
            spacing: Config.px(4)
            PanelButton {
                icon: DoNotDisturb.on ? "bell-sleep" : "bell"
                chosen: DoNotDisturb.on
                onClicked: DoNotDisturb.set(!DoNotDisturb.on)
            }
            PanelButton {
                visible: Notifications.entries.length > 0
                text: "Clear"
                onClicked: Notifications.clear()
            }
        }
    }

    Flickable {
        id: list
        visible: panel.programs.length > 0
        width: panel.across
        height: Math.min(contentHeight, Config.px(560))
        contentHeight: inside.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: inside
            width: parent.width
            spacing: Config.px(8)

            Repeater {
                model: ScriptModel { values: panel.programs }
                Column {
                    id: program
                    required property string modelData
                    readonly property var all: Notifications.entries.filter(e => e.app === modelData)
                    readonly property bool open: panel.unfolded.includes(modelData)
                    width: inside.width
                    spacing: Config.px(4)

                    Repeater {
                        model: ScriptModel { values: program.open ? program.all : program.all.slice(0, 1) }
                        NoticeCard {
                            required property var modelData
                            width: program.width
                            entry: modelData
                            backed: true
                        }
                    }
                    Item {
                        visible: program.all.length > 1
                        width: parent.width
                        height: Config.px(30)
                        PanelButton {
                            implicitHeight: parent.height
                            icon: program.open ? "expand_less" : "expand_more"
                            text: program.open ? "Show less" : `${program.all.length - 1} more`
                            onClicked: panel.unfolded = program.open
                                ? panel.unfolded.filter(p => p !== program.modelData) : [...panel.unfolded, program.modelData]
                        }
                        PanelButton {
                            anchors.right: parent.right
                            implicitHeight: parent.height
                            text: `Clear these ${program.all.length}`
                            onClicked: program.all.forEach(e => Notifications.remove(e))
                        }
                    }
                }
            }
        }
    }
}

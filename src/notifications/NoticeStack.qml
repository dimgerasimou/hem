// SPDX-License-Identifier: GPL-3.0-or-later
// The notifications that show by themselves, the newest at the edge of the
// screen.

import QtQuick
import Quickshell
import qs.common
import qs.config
import qs.panels
import qs.services

Item {
    id: stack

    required property var entries
    required property bool upwards      // the edge is below
    property bool glass: false          // each on its own, or all in the island
    readonly property bool live: entries.length > 0
    readonly property int edge: glass ? 0 : Config.px(8)
    readonly property size wanted: Qt.size(Config.px(Config.notifications.width), column.implicitHeight + 2 * edge)
    readonly property var regions: shown.regions

    // they stay in sight while the last one goes away
    property var _entries: []
    onEntriesChanged: if (entries.length > 0) _entries = entries
    Component.onCompleted: _entries = entries
    readonly property int most: Config.notifications.most
    readonly property bool typing: live && shown.all.some(card => card.typing)

    readonly property bool _held: live && (hover.hovered || typing)
    on_HeldChanged: Notifications.holding += _held ? 1 : -1
    Component.onDestruction: if (_held) Notifications.holding--
    HoverHandler { id: hover }

    Column {
        id: column
        x: stack.edge
        y: stack.edge
        width: stack.wanted.width - 2 * stack.edge
        spacing: Config.px(8)

        move: Transition { NumberAnimation { property: "y"; duration: 260; easing.type: Easing.OutCubic } }
        add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 220 } }

        More { visible: stack.upwards && count > 0 }
        Repeater {
            id: shown
            readonly property var all: {
                shown.count;
                return Array.from({ length: count }, (_, i) => itemAt(i)?.card).filter(card => card);
            }
            readonly property var regions: {
                shown.count;
                return Array.from({ length: count }, (_, i) => itemAt(i)?.region).filter(region => region);
            }
            model: ScriptModel {
                values: {
                    const first = stack._entries.slice(0, stack.most);
                    return stack.upwards ? first.reverse() : first;
                }
            }
            Item {
                id: place
                required property var modelData
                readonly property alias card: card
                readonly property Region region: Region {
                    item: back
                    radius: back.radius
                }
                width: column.width
                height: card.height

                Glass {
                    id: back
                    visible: stack.glass
                    anchors.fill: parent
                    radius: Config.px(20)
                }
                NoticeCard {
                    id: card
                    width: parent.width
                    entry: place.modelData
                    backed: !stack.glass && shown.count > 1
                }
            }
        }
        More { visible: !stack.upwards && count > 0 }
    }

    component More: PanelButton {
        readonly property int count: stack._entries.length - stack.most
        implicitHeight: Config.px(32)
        text: `${count} more`
        onClicked: Commands.panel("notifications", Monitors.active)
        Glass {
            visible: stack.glass
            anchors.fill: parent
            z: -1
        }
    }
}

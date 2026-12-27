// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.config

BarItem {
    id: item

    readonly property var programs: SystemTray.items.values.filter(p => p.status !== Status.Passive
        && !options.hide.some(name => Config.matches(name, p.id) || Config.matches(name, p.title)))
    shown: programs.length > 0
    ends: 0
    spacing: 0

    Repeater {
        model: item.programs
        MouseArea {
            id: program
            required property SystemTrayItem modelData

            width: item.bar.unit(Math.max(30, item.options.size + 10))
            height: Math.min(width, item.bar.itemSize)
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onClicked: event => {
                if (event.button === Qt.MiddleButton)
                    modelData.secondaryActivate();
                else if (modelData.hasMenu && (event.button === Qt.RightButton || modelData.onlyMenu))
                    menu.show(program, modelData.menu);
                else
                    modelData.activate();
            }
            onWheel: event => modelData.scroll(event.angleDelta.y || event.angleDelta.x, event.angleDelta.y === 0)

            Rectangle {
                anchors.fill: parent
                radius: width / 2 * item.bar.roundness
                color: Config.theme.text
                opacity: program.containsMouse || menu.open && menu.button === program ? 0.13 : 0
                Behavior on opacity { NumberAnimation { duration: 150 } }
            }
            IconImage {
                anchors.centerIn: parent
                implicitSize: item.bar.unit(item.options.size)
                source: program.modelData.icon
                scale: program.pressed ? 0.9 : 1
                Behavior on scale { NumberAnimation { duration: 140 } }
            }
        }
    }

    TrayMenu {
        id: menu
        bar: item.bar
    }
}

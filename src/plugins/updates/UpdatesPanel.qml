// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Quickshell
import qs.common
import qs.config
import qs.panels
import qs.plugins

PanelContent {
    id: panel

    readonly property int across: Config.px(400)
    readonly property int count: Updates.packages.length
    readonly property bool kernel: Updates.packages.some(p => /^linux(-(lts|zen|hardened|rt|rt-lts|cachyos))?$/.test(p.name))

    function ago(date) {
        const minutes = Math.floor((clock.date - date) / 60000);
        return minutes < 1 ? "just now" : minutes < 60 ? `${minutes} min ago`
            : `${Math.floor(minutes / 60)} h ago`;
    }

    SystemClock {
        id: clock
        enabled: panel.open
        precision: SystemClock.Minutes
    }

    Item {
        width: panel.across
        height: Config.px(38)

        Column {
            anchors.verticalCenter: parent.verticalCenter
            Label {
                text: panel.count === 0 ? "Up to date" : panel.count === 1 ? "1 update" : `${panel.count} updates`
                font.pixelSize: Config.px(16)
            }
            PanelHeading {
                text: Updates.checking ? "Checking..." : Updates.failed ? "Couldn't check, trying again soon"
                    : Updates.checked ? `Checked ${panel.ago(Updates.checked)}` : ""
                font.pixelSize: Config.px(12)
            }
        }
        PanelButton {
            id: refresh
            anchors.right: parent.right
            icon: "refresh"
            enabled: !Updates.checking
            onClicked: Updates.check()
            RotationAnimator {
                target: refresh.picture
                running: Updates.checking && panel.open
                from: 0
                to: 360
                duration: 900
                loops: Animation.Infinite
                onRunningChanged: if (!running) refresh.picture.rotation = 0
            }
        }
    }

    ListView {
        id: list
        readonly property int row: Config.px(32)
        visible: panel.count > 0
        width: panel.across
        height: row * Math.min(count, Plugins.options.updates.rows)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: Updates.packages

        delegate: Item {
            id: entry
            required property var modelData
            width: list.width
            height: list.row

            Label {
                id: name
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, parent.width * 0.45)
                text: entry.modelData.name
                elide: Text.ElideRight
                font.pixelSize: Config.px(14)
            }
            Label {
                anchors {
                    left: name.right
                    leftMargin: Config.px(6)
                    baseline: name.baseline
                }
                visible: entry.modelData.aur
                text: "AUR"
                color: Config.theme.accent
                font.pixelSize: Config.px(10)
            }
            Row {
                id: versions
                anchors {
                    right: parent.right
                    rightMargin: Config.px(10)
                    verticalCenter: parent.verticalCenter
                }
                readonly property real room: (parent.width - name.width - arrow.width) / 2 - Config.px(entry.modelData.aur ? 25 : 10)
                Version {
                    text: entry.modelData.from
                    width: Math.min(implicitWidth, Math.max(versions.room, 2 * versions.room - to.implicitWidth))
                    opacity: 0.6
                }
                Version {
                    id: arrow
                    text: "  →  "
                    opacity: 0.6
                }
                Version {
                    id: to
                    text: entry.modelData.to
                    width: Math.min(implicitWidth, versions.room)
                    color: Config.theme.good
                }
            }
        }

        // where the list is, when there is more of it
        Rectangle {
            parent: list
            visible: list.contentHeight > list.height
            x: parent.width - width
            y: list.visibleArea.yPosition * list.height
            width: Config.px(3)
            height: list.visibleArea.heightRatio * list.height
            radius: width / 2
            color: Qt.alpha(Config.theme.text, 0.3)
        }
    }

    Row {
        visible: panel.kernel || Updates.needsRestart
        spacing: Config.px(8)
        Icon {
            name: "reboot"
            color: Config.theme.warning
            font.pixelSize: Config.px(18)
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            text: Updates.needsRestart ? "Restart to use the new kernel" : "The kernel is among them, so restart afterwards"
            color: Config.theme.warning
            font.pixelSize: Config.px(13)
        }
    }

    PanelButton {
        visible: panel.count > 0
        width: panel.across
        chosen: true
        centred: true
        icon: "upgrade"
        text: "Update"
        onClicked: {
            Updates.install();
            panel.done();
        }
    }

    component Version: Label {
        elide: Text.ElideRight
        font.pixelSize: Config.px(13)
        font.weight: Font.Medium
        font.features: ({ "tnum": 1 })
    }
}

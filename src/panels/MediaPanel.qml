// SPDX-License-Identifier: GPL-3.0-or-later
// What plays, how far it is, and buttons for it.

import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.common
import qs.config
import qs.services

PanelContent {
    id: panel

    readonly property int across: Config.px(400)
    readonly property MprisPlayer player: Media.player
    onPlayerChanged: if (!player) done()

    function clock(seconds) {
        const all = Math.max(0, Math.floor(seconds));
        const hours = Math.floor(all / 3600);
        const two = n => String(n).padStart(2, "0");
        return (hours > 0 ? `${hours}:${two(Math.floor(all / 60) % 60)}` : Math.floor(all / 60)) + `:${two(all % 60)}`;
    }

    // the player only tells its position when it jumps
    Timer {
        interval: 1000
        repeat: true
        triggeredOnStart: true
        running: panel.open && (panel.player?.isPlaying ?? false)
        onTriggered: panel.player.positionChanged()
    }

    Row {
        spacing: Config.px(16)

        MediaPicture {
            id: picture
            size: Config.px(112)
            radius: Config.px(14)
            source: panel.player?.trackArtUrl ?? ""
        }
        Item {
            width: panel.across - picture.width - parent.spacing
            height: picture.height

            Label {
                id: title
                width: parent.width
                text: panel.player?.trackTitle ?? ""
                elide: Text.ElideRight
            }
            PanelHeading {
                anchors.top: title.bottom
                width: parent.width
                text: panel.player?.trackArtist || (panel.player?.identity ?? "")
                elide: Text.ElideRight
            }

            // how far it is; a click or a pull goes there
            MouseArea {
                id: way
                readonly property real total: panel.player?.lengthSupported ? panel.player.length : 0
                readonly property real reached: pressed ? wanted : total > 0 ? Math.min(1, panel.player.position / total) : 0
                property real wanted
                visible: total > 0 && (panel.player?.positionSupported ?? false)
                enabled: panel.player?.canSeek ?? false
                y: Config.px(48)
                width: parent.width
                height: Config.px(16)
                preventStealing: true
                onPressed: event => follow(event.x)
                onPositionChanged: event => follow(event.x)
                onReleased: panel.player.position = wanted * total
                function follow(x) {
                    wanted = Math.max(0, Math.min(1, x / width));
                }

                LevelBar {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    part: way.reached
                }
            }

            Row {
                anchors {
                    bottom: parent.bottom
                    horizontalCenter: parent.horizontalCenter
                }
                spacing: Config.px(6)
                PanelButton {
                    icon: "skip_previous"
                    enabled: panel.player?.canGoPrevious ?? false
                    opacity: enabled ? 1 : 0.4
                    onClicked: panel.player.previous()
                }
                PanelButton {
                    icon: panel.player?.isPlaying ? "pause" : "play_arrow"
                    chosen: true
                    enabled: panel.player?.canTogglePlaying ?? false
                    onClicked: panel.player.togglePlaying()
                }
                PanelButton {
                    icon: "skip_next"
                    enabled: panel.player?.canGoNext ?? false
                    opacity: enabled ? 1 : 0.4
                    onClicked: panel.player.next()
                }
            }
            component Time: PanelHeading {
                visible: way.visible
                anchors.bottom: parent.bottom
                anchors.bottomMargin: Config.px(10)
                font.pixelSize: Config.px(12)
                font.features: ({ "tnum": 1 })
            }
            Time { text: panel.clock(way.reached * way.total) }
            Time {
                anchors.right: parent.right
                text: panel.clock(way.total)
            }
        }
    }

    // the others
    Flow {
        visible: Media.players.length > 1
        width: panel.across
        spacing: Config.px(6)
        Repeater {
            model: ScriptModel { values: Media.players }
            PanelButton {
                required property MprisPlayer modelData
                implicitHeight: Config.px(32)
                chosen: modelData === panel.player
                longest: Config.px(160)
                text: modelData.identity
                onClicked: Media.choose(modelData)
            }
        }
    }
}

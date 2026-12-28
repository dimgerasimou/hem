// SPDX-License-Identifier: GPL-3.0-or-later
// The timers, and a line and buttons to start one.

import QtQuick
import Quickshell
import qs.common
import qs.config
import qs.panels
import qs.plugins

PanelContent {
    id: panel

    readonly property int across: Config.px(360)

    function reset() {
        field.problem = false;
        Qt.callLater(field.take);
    }

    PanelField {
        id: field
        property bool problem: false
        width: panel.across
        hint: problem ? "A time first, such as 10m" : "10m Tea, or 14:30 Call"
        onAccepted: text => {
            const timer = Timers.parse(text, true);
            if (timer)
                Timers.start(timer);
            problem = !timer;
            take();
        }
        onCancelled: panel.done()
    }

    Row {
        id: presets
        readonly property var all: Array.from(Plugins.options.timers.presets).map(p => Timers.parse(p, true)).filter(p => p)
        visible: all.length > 0
        spacing: Config.px(6)
        Repeater {
            model: presets.all
            PanelButton {
                required property var modelData
                implicitHeight: Config.px(34)
                width: (panel.across - (presets.all.length - 1) * presets.spacing) / presets.all.length
                centred: true
                text: Timers.brief(modelData)
                onClicked: Timers.start(modelData)
                Rectangle {
                    anchors.fill: parent
                    z: -1
                    radius: height / 2
                    color: Qt.alpha(Config.theme.text, 0.1)
                }
            }
        }
    }

    Flickable {
        visible: Timers.entries.length > 0
        width: panel.across
        height: Math.min(contentHeight, Config.px(420))
        contentHeight: inside.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: inside
            width: parent.width
            spacing: Config.px(8)

            Repeater {
                model: ScriptModel { values: Timers.entries }
                Rectangle {
                    id: timer
                    required property var modelData
                    width: inside.width
                    height: Config.px(92)
                    radius: Config.px(18)
                    color: Qt.alpha(Config.theme.text, 0.07)

                    Label {
                        x: Config.px(16)
                        y: Config.px(12)
                        text: timer.modelData.ringing ? "Time is up" : Timers.clock(timer.modelData.remaining)
                        opacity: timer.modelData.paused ? 0.6 : 1
                        font.pixelSize: Config.px(24)
                        font.features: ({ "tnum": 1 })
                    }
                    Label {
                        x: Config.px(16)
                        y: Config.px(44)
                        width: parent.width - 2 * x
                        text: Timers.title(timer.modelData) + (timer.modelData.ringing ? "" : timer.modelData.paused ? " · paused"
                            : ` · ${Qt.formatDateTime(new Date(timer.modelData.ends), "HH:mm")}`)
                        opacity: 0.7
                        elide: Text.ElideRight
                        font.pixelSize: Config.px(13)
                    }
                    LevelBar {
                        x: Config.px(16)
                        y: parent.height - height - Config.px(14)
                        width: parent.width - 2 * x
                        part: Math.min(1, timer.modelData.remaining / timer.modelData.seconds)
                        opacity: timer.modelData.paused ? 0.5 : 1
                    }
                    Row {
                        anchors {
                            right: parent.right
                            rightMargin: Config.px(8)
                        }
                        y: Config.px(8)
                        PanelButton {
                            icon: timer.modelData.ringing ? "snooze" : timer.modelData.paused ? "play_arrow" : "pause"
                            onClicked: timer.modelData.ringing ? Timers.snooze(timer.modelData)
                                : Timers.pause(timer.modelData, !timer.modelData.paused)
                        }
                        PanelButton {
                            icon: "close"
                            onClicked: Timers.remove(timer.modelData)
                        }
                    }
                }
            }
        }
    }
}

// SPDX-License-Identifier: GPL-3.0-or-later
// One row of the quick settings. How big its parts are follows from how many there
// are: one or two are wide, more are small, and next to a slider only the icon shows.

import QtQuick
import Quickshell
import qs.common
import qs.config
import qs.services

Item {
    id: row

    required property var quick
    required property var known         // all there are, by name
    required property var names

    readonly property var shown: names.filter(name => known[name]?.there)
    readonly property bool hasSlider: shown.some(name => known[name].kind === "slider")
    readonly property int wide: shown.filter(name => !isBare(name)).length

    function isBare(name) {
        return known[name].kind === "button" || hasSlider && known[name].kind === "tile";
    }

    readonly property bool card: Config.quick.style === "cards"
    readonly property int edge: card ? Config.px(8) : 0
    readonly property int gap: Config.px(card ? 4 : 10)
    readonly property real room: width - 2 * edge - (shown.length - 1) * gap
    readonly property real bareWidth: wide === 0 ? room / shown.length : Config.px(hasSlider ? 42 : 52)

    implicitHeight: all.height + 2 * edge

    Rectangle {
        visible: row.card
        anchors.fill: parent
        radius: Config.px(20)
        color: Qt.alpha(Config.theme.text, 0.08)
    }

    Column {
        id: all
        x: row.edge
        y: row.edge
        width: parent.width - 2 * x
        spacing: Config.px(8)

        Row {
            id: line
            spacing: row.gap
            height: {
                let tall = 0;
                for (let i = 0; i < made.count; i++)
                    tall = Math.max(tall, made.itemAt(i)?.implicitHeight ?? 0);
                return tall;
            }
            Repeater {
                id: made
                model: ScriptModel { values: row.shown }
                Loader {
                    id: place
                    required property string modelData
                    readonly property var part: row.known[modelData] ?? {}
                    readonly property bool bare: row.isBare(modelData)
                    readonly property bool fills: ["tile", "button"].includes(part.kind)
                    y: Math.round((line.height - height) / 2)
                    width: bare ? row.bareWidth : (row.room - (row.shown.length - row.wide) * row.bareWidth) / row.wide
                    height: fills ? line.height : implicitHeight
                    sourceComponent: ({ volume: volume, brightness: brightness, profiles: profiles, media: media,
                        battery: battery })[modelData] ?? tile

                    Component {
                        id: tile
                        QuickTile {
                            icon: place.part.icon ?? ""
                            title: place.part.title ?? ""
                            text: place.part.text ?? (place.part.on ? "On" : "Off")
                            on: place.part.on ?? false
                            more: !!(place.part.page || place.part.panel)
                            bare: place.bare
                            small: row.wide > 2
                            onToggled: row.quick.run(place.part)
                            onOpened: place.part.other ? place.part.other() : row.quick.open(place.part)
                        }
                    }
                    Component {
                        id: volume
                        QuickSlider {
                            icon: Icons.volume(Audio.output.percent, Audio.output.muted)
                            text: Audio.output.name
                            value: Audio.output.percent
                            max: Math.max(100, Audio.output.max)
                            muted: Audio.output.muted
                            onMoved: percent => Audio.output.set(percent)
                            onIconClicked: Audio.output.toggleMute()
                            onOpened: row.quick.open({ panel: "sound" })
                        }
                    }
                    Component {
                        id: brightness
                        QuickSlider {
                            icon: "brightness"
                            text: row.levelName(row.level)
                            value: Brightness.levels[row.level] ?? 0
                            step: Config.controls.brightness.step
                            more: row.otherLevels.length > 0
                            arrow: "expand_more"
                            turned: row.quick.unfolded
                            onMoved: percent => Brightness.set(row.level, percent)
                            onOpened: row.quick.unfolded = !row.quick.unfolded
                        }
                    }
                    Component {
                        id: profiles
                        ProfileSwitch {
                            named: row.shown.length === 1
                            filled: !row.card
                        }
                    }
                    Component {
                        id: media
                        QuickMedia { onOpened: row.quick.open({ panel: "media" }) }
                    }
                    Component {
                        id: battery
                        QuickBattery {}
                    }
                }
            }
        }

        // the other brightnesses
        Repeater {
            model: ScriptModel { values: row.quick.unfolded && row.shown.includes("brightness") ? row.otherLevels : [] }
            PanelSlider {
                required property string modelData
                width: all.width
                height: Config.px(42)
                icon: modelData === "kbd" ? "keyboard" : "brightness"
                text: row.levelName(modelData)
                value: Brightness.levels[modelData] ?? 0
                step: Config.controls.brightness.step
                onMoved: percent => Brightness.set(modelData, percent)
            }
        }
    }

    // everything whose brightness is known, this monitor first
    readonly property var levels: [quick.monitor, ...Quickshell.screens.map(s => s.name).filter(name => name !== quick.monitor), "kbd"]
        .filter(name => name in Brightness.levels)
    readonly property string level: levels[0] ?? ""
    readonly property var otherLevels: levels.slice(1)
    function levelName(name) {
        return name === "kbd" ? "Keyboard" : Monitors.nameOf(name);
    }
}

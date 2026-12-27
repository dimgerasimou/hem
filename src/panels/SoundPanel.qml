// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.common
import qs.config
import qs.services

PanelContent {
    id: sound

    readonly property int across: Config.px(340)
    property bool showHidden: false
    property PwNode edited: null
    property PwNode current: null       // for the keys, once one is pressed

    readonly property var programs: !Config.panels.sound.programs ? []
        : Audio.programs.filter(n => n.audio.volumes.length > 0 && visibleNow(n))    // known once it plays

    function visibleNow(node) {
        return showHidden || !SoundList.hidden(node);
    }

    function reset() {
        showHidden = false;
        edited = null;
        current = null;
    }

    function stopEditing() {
        edited = null;
        forceActiveFocus();
    }

    // volumes are only known of what is tracked
    PwObjectTracker {
        objects: sound.open ? [...Audio.outputs, ...Audio.inputs, ...Audio.programs] : []
    }

    Keys.onPressed: event => {
        const all = [Audio.output.node, ...outputs.others, Audio.input.node, ...inputs.others, ...programs].filter(n => n);
        const go = by => current = all[Math.max(0, Math.min(all.length - 1, Math.max(0, all.indexOf(current)) + by))];
        const actions = {
            [Qt.Key_Down]: () => go(1),
            [Qt.Key_Tab]: () => go(1),
            [Qt.Key_Up]: () => go(-1),
            [Qt.Key_Backtab]: () => go(-1),
            [Qt.Key_Right]: () => step(current, Config.controls.volume.step),
            [Qt.Key_Left]: () => step(current, -Config.controls.volume.step),
            [Qt.Key_Return]: () => choose(current),
            [Qt.Key_Enter]: () => choose(current),
            [Qt.Key_F2]: () => edited = current
        };
        event.accepted = event.key in actions;
        if (event.accepted)
            actions[event.key]();
    }

    function step(node, by) {
        const device = [Audio.output, Audio.input].find(d => d.node === node);
        if (device)
            device.step(by);
        else if (node?.isStream)
            node.audio.volume = Math.max(0, Math.min(1, node.audio.volume + by / 100));
    }

    function choose(node) {
        if (!node || node.isStream)
            return;
        Audio.use(node);
        done();
    }

    Device {
        id: outputs
        title: "Output"
        device: Audio.output
        all: Audio.outputs
        icon: Icons.volume(Audio.output.percent, Audio.output.muted)
    }
    Device {
        id: inputs
        title: "Input"
        device: Audio.input
        all: Audio.inputs
        icon: Audio.input.muted ? "microphone-off" : "microphone"
    }
    Column {
        visible: sound.programs.length > 0
        spacing: Config.px(6)

        PanelHeading { text: "Programs" }
        Repeater {
            model: ScriptModel { values: sound.programs }
            SoundRow {
                id: program
                required property PwNode modelData
                readonly property PwNodeAudio audio: modelData.audio
                panel: sound
                node: modelData
                neighbours: sound.programs
                PanelSlider {
                    width: parent.width
                    text: Audio.programName(program.modelData)
                    value: Math.round((program.audio?.volume ?? 0) * 100)
                    muted: program.audio?.muted ?? false
                    icon: Icons.volume(value, muted)
                    onMoved: percent => {
                        program.audio.volume = percent / 100;
                        program.audio.muted = false;
                    }
                    onIconClicked: program.audio.muted = !program.audio.muted
                }
            }
        }
    }
    PanelButton {
        readonly property int count: [...Audio.outputs, ...Audio.inputs].filter(n => SoundList.hidden(n)).length
        visible: count > 0
        implicitHeight: Config.px(28)
        opacity: 0.65
        icon: sound.showHidden ? "eye-off" : "eye"
        text: sound.showHidden ? "Leave out hidden ones" : `Show ${count} hidden`
        onClicked: sound.showHidden = !sound.showHidden
    }

    component Device: Column {
        id: group
        property string title
        property AudioDevice device
        property var all
        property alias icon: level.icon
        readonly property var others: all.filter(n => n !== device.node && sound.visibleNow(n))

        visible: device.node !== null || others.length > 0
        spacing: Config.px(6)

        PanelHeading { text: group.title }
        SoundRow {
            visible: node !== null
            panel: sound
            node: group.device.node
            PanelSlider {
                id: level
                width: parent.width
                text: group.device.name
                value: group.device.percent
                max: Math.max(100, group.device.max)
                muted: group.device.muted
                onMoved: percent => group.device.set(percent)
                onIconClicked: group.device.toggleMute()
            }
        }
        Repeater {
            model: ScriptModel { values: group.others }
            SoundRow {
                id: other
                required property PwNode modelData
                panel: sound
                node: modelData
                neighbours: group.others
                PanelButton {
                    width: parent.width
                    longest: width - Config.px(54)
                    icon: group.device === Audio.input ? "microphone" : Icons.device(other.modelData)
                    text: SoundList.name(other.modelData)
                    onClicked: Audio.use(other.modelData)
                }
            }
        }
    }
}

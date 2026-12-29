// SPDX-License-Identifier: GPL-3.0-or-later
// Who listens to the microphone and who sees the screen, from PipeWire.
pragma Singleton

import Quickshell
import Quickshell.Services.Pipewire
import qs.config
import qs.plugins
import qs.services

Singleton {
    id: root

    // the programs, as nodes
    readonly property var listeners: _nodes(_listening.filter(l => l.state === PwLinkState.Active).map(l => l.target))
    readonly property var viewers: _nodes(_showing.map(l => l.target))
    readonly property bool screenShared: ScreenShare.on
    readonly property var names: _unique([...listeners, ...viewers].map(name))

    function name(node) {
        // only what listens can have a name of its own in sound.toml
        return node.isStream ? SoundList.name(node) : node.properties["application.name"] || node.description || node.name;
    }

    // What a program plays can be recorded too: that comes from an output.
    readonly property var _listening: Pipewire.linkGroups.values.filter(l =>
        l.target?.type === PwNodeType.AudioInStream && l.source && !l.source.isSink && !l.source.isStream)
    readonly property var _showing: Pipewire.linkGroups.values.filter(l => l.target && ScreenShare.screens.includes(l.source))

    function _nodes(nodes) {
        return _unique(nodes).filter(n => !Plugins.options.privacy.hide.some(p => Config.matches(p, name(n))));
    }

    function _unique(list) {
        return list.filter((entry, i) => list.indexOf(entry) === i);
    }

    PwObjectTracker {
        objects: [...root._listening, ...root._listening.map(l => l.target), ...root._showing.map(l => l.target)]
    }
}

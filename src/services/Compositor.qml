// SPDX-License-Identifier: GPL-3.0-or-later
// The compositor that is running, for the rest of hem. The plugin with its name
// does the work; plugins/PluginCompositor.qml tells what each of these is.
pragma Singleton

import QtQuick
import Quickshell
import qs.config
import qs.plugins
import "../plugins/mistake.js" as Plugin

Singleton {
    id: root

    readonly property string activeMonitor: _now.activeMonitor
    readonly property string windowTitle: _now.windowTitle
    readonly property string language: _now.language
    readonly property var desks: _now.desks
    readonly property var layouts: _now.layouts
    readonly property bool hasNightLight: _now.hasNightLight
    readonly property bool nightLight: _now.nightLight

    signal languageSwitched()
    signal command(line: string)

    function nextLanguage() { _now.nextLanguage(); }
    function readNightLight() { _now.readNightLight(); }
    function setNightLight(on) { _now.setNightLight(on); }
    function isFullscreen(monitor) { return _now.isFullscreen(monitor); }
    function run(command) { _now.run(command); }
    function focusApp(names) { _now.focusApp(names); }
    function windowsOn(monitor) { return _now.windowsOn(monitor); }
    function scratchpadsOn(monitor) { return _now.scratchpadsOn(monitor); }
    function readWindows() { _now.readWindows(); }
    function showWindow(monitor, tag, address) { _now.showWindow(monitor, tag, address); }
    function moveWindow(monitor, address, tag) { _now.moveWindow(monitor, address, tag); }
    function closeWindow(address) { _now.closeWindow(address); }
    function showTag(monitor, number) { _now.showTag(monitor, number); }
    function toggleTag(monitor, number) { _now.toggleTag(monitor, number); }
    function layoutName(name) { return Config.nameOf(name, name.charAt(0).toUpperCase() + name.slice(1)); }
    function setLayout(monitor, name) { _now.setLayout(monitor, name); }
    function nextLayout(monitor) { _now.nextLayout(monitor); }
    function toggleFullLayout(monitor) { _now.toggleFullLayout(monitor); }
    function animate(namespace, entrance) { _now.animate(namespace, entrance); }

    // for `hem check`
    readonly property string problem: _file || !_name ? ""
        : `there is no plugin for ${_name}, so hem doesn't know its tags, layouts and languages`

    // bin/hem finds the file
    readonly property string _file: Quickshell.env("HEM_COMPOSITOR") || ""
    readonly property string _name: Quickshell.env("XDG_CURRENT_DESKTOP") || ""

    property PluginCompositor _now: any
    PluginCompositor { id: any }

    Component.onCompleted: {
        if (_file)
            _start();
        _now.languageSwitched.connect(languageSwitched);
        _now.command.connect(command);
    }

    function _start() {
        const folder = _file.replace(/\/[^/]*$/, "");
        const component = Qt.createComponent(`file://${_file}`);
        const made = component.status === Component.Ready ? component.createObject(root) : null;
        if (made instanceof PluginCompositor) {
            _now = made;
            return;
        }
        made?.destroy();
        Config.compositorProblem = `plugin "${folder.split("/").pop()}": `
            + (Plugin.mistake(component, folder) || "Compositor.qml has to be a PluginCompositor { }");
    }
}

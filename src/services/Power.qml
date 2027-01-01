// SPDX-License-Identifier: GPL-3.0-or-later
// The charger, the battery and the power profile in use.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.config
import qs.plugins

Singleton {
    id: root

    readonly property bool hasBattery: UPower.displayDevice.ready && UPower.displayDevice.isLaptopBattery
    readonly property bool onBattery: UPower.onBattery
    readonly property int percent: hasBattery ? Math.round(UPower.displayDevice.percentage * 100) : -1
    readonly property int minutesLeft: Math.round((onBattery ? UPower.displayDevice.timeToEmpty
        : UPower.displayDevice.timeToFull) / 60)

    // the power profile in use, and all there are
    property string profile: ""
    readonly property var profiles: Array.from(Plugins.profiles?.names ?? [])

    signal chargerChanged()
    signal batteryLow()
    signal profileSwitched()
    signal profileAsked()       // by a command, before it is in use

    // the one just chosen, until it is in use or didn't work
    property string wanted: ""
    Timer {
        id: patience
        interval: 10000
        onTriggered: root.wanted = ""
    }

    function setProfile(name) {
        wanted = name;
        calm.restart();
    }

    function askProfile(name) {
        setProfile(name);
        profileAsked();
    }

    // Changing it can hold up the whole computer for a moment, so the panel
    // moves first.
    Timer {
        id: calm
        interval: Config.bar.animation === "none" ? 0 : 600
        onTriggered: {
            patience.restart();
            Plugins.profiles?.use(root.wanted);
        }
    }

    function profileName(name) {
        return Config.nameOf(name, name.charAt(0).toUpperCase() + name.slice(1));
    }

    property bool _started: false
    property int _before: -1

    onOnBatteryChanged: {
        if (_started && hasBattery)
            chargerChanged();
    }

    onPercentChanged: {
        const before = _before;
        _before = percent;
        if (_started && onBattery && before >= 0
                && Config.popup.low_battery.some(level => before > level && percent <= level && percent >= 0))
            batteryLow();
    }

    readonly property var _now: ({ from: Plugins.profiles, name: Plugins.profiles?.used ?? "" })
    property var _from: null
    on_NowChanged: _switch()
    Component.onCompleted: _switch()

    function _switch() {
        const { from, name } = _now;
        if (name === wanted)
            wanted = "";
        const first = profile === "" || from !== _from;
        _from = from;
        if (name === profile)
            return;
        profile = name;
        if (_started && !first)
            profileSwitched();
    }

    // the first answers are not changes
    Timer {
        interval: 2000
        running: true
        onTriggered: root._started = true
    }
}

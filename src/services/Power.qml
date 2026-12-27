// SPDX-License-Identifier: GPL-3.0-or-later
// The charger, the battery and the power profile in use.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.config

Singleton {
    id: root

    readonly property bool hasBattery: UPower.displayDevice.ready && UPower.displayDevice.isLaptopBattery
    readonly property bool onBattery: UPower.onBattery
    readonly property int percent: hasBattery ? Math.round(UPower.displayDevice.percentage * 100) : -1
    readonly property int minutesLeft: Math.round((onBattery ? UPower.displayDevice.timeToEmpty
        : UPower.displayDevice.timeToFull) / 60)

    // the power profile in use, and all there are
    property string profile: ""
    readonly property var profiles: _file !== "" ? Config.controls.power_profile.profiles
        : _names.slice(0, PowerProfiles.hasPerformanceProfile ? 3 : 2)

    signal chargerChanged()
    signal batteryLow()
    signal profileSwitched()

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

    // Changing it can hold up the whole computer for a moment, so the panel
    // moves first.
    Timer {
        id: calm
        interval: Config.bar.animation === "none" ? 0 : 600
        onTriggered: {
            patience.restart();
            if (root._file !== "")
                Compositor.run(Config.controls.power_profile.set.replace(/\{profile\}/g, root.wanted));
            else
                PowerProfiles.profile = root._names.indexOf(root.wanted);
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

    readonly property string _file: Config.controls.power_profile.file
    readonly property var _names: ["Power saver", "Balanced", "Performance"]       // the daemon's
    readonly property string _daemon: _file !== "" ? "" : _names[PowerProfiles.profile]
    on_DaemonChanged: _switchTo(_daemon)
    Component.onCompleted: _switchTo(_daemon)

    function _switchTo(name) {
        if (name === wanted)
            wanted = "";
        if (name === "" || name === profile)
            return;
        const first = profile === "";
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

    FileView {
        path: root._file
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root._switchTo(text().trim())     // empty while it is being written
    }
}

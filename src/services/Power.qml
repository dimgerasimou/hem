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
    property string profile: ""

    signal chargerChanged()
    signal batteryLow()
    signal profileSwitched()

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
    readonly property string _daemon: _file !== "" ? ""
        : ["Power saver", "Balanced", "Performance"][PowerProfiles.profile]
    on_DaemonChanged: _switchTo(_daemon)
    Component.onCompleted: _switchTo(_daemon)

    function _switchTo(name) {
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

// SPDX-License-Identifier: GPL-3.0-or-later
// The power profiles.

import QtQuick
import qs.common
import qs.config
import qs.services

PanelSwitch {
    property bool named: true
    property bool filled: true

    color: Qt.alpha(Config.theme.text, filled ? 0.1 : 0)
    choices: Power.profiles.map(name => ({ key: name, icon: Icons.profile(name), title: named ? Power.profileName(name) : "" }))
    chosen: Power.wanted || Power.profile
    onPicked: name => Power.setProfile(name)
}

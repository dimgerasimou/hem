// SPDX-License-Identifier: GPL-3.0-or-later
// The power profiles.

import QtQuick
import qs.common
import qs.services

PanelSwitch {
    choices: Power.profiles.map(name => ({ key: name, icon: Icons.profile(name), title: Power.profileName(name) }))
    chosen: Power.wanted || Power.profile
    onPicked: name => Power.setProfile(name)
}

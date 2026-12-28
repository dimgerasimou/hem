// SPDX-License-Identifier: GPL-3.0-or-later
// Where the power profiles come from: the `profiles` of a Plugin. controls.toml
// chooses between several.

import Quickshell

Scope {
    property bool works: true           // false if this computer doesn't have it
    property var names: []              // to choose from, in that order
    property string used: ""            // the one in use
    function use(name) {}
}

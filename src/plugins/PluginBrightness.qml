// SPDX-License-Identifier: GPL-3.0-or-later
// What changes the brightness: the `brightness` of a Plugin. controls.toml
// chooses between several.

import Quickshell

Scope {
    property bool works: true           // false if this computer doesn't have it

    // Each returns a program that prints the percent, as ["name", "word"], or [] if
    // it can't. The monitor is a name such as "eDP-1", or "kbd" for the keyboard.
    function read(monitor) { return []; }
    function change(monitor, action, amount) { return []; }     // up, down or set
}

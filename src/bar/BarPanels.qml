// SPDX-License-Identifier: GPL-3.0-or-later
// The panels that open next to a bar, each made when it is first wanted.

import QtQuick
import Quickshell

Scope {
    id: root

    required property var bar
    property var names: []

    // opens it by an item, or closes it
    function toggle(name, at) {
        if (!names.includes(name))
            names = [...names, name];
        made.instances.find(p => p.modelData === name).turn(at);
    }

    Variants {
        id: made
        model: root.names
        ContentPanel { bar: root.bar }
    }
}

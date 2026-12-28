// SPDX-License-Identifier: GPL-3.0-or-later
// Any of a few. If their order matters, the picked ones come first and can be
// dragged.

import QtQuick

OptionControl {
    id: root
    readonly property var all: option.schema.items.enum
    readonly property bool inOrder: option.schema.ordered ?? false
    implicitWidth: room
    implicitHeight: chips.height

    Chips {
        id: chips
        width: root.room
        words: {
            const now = Array.from(root.value);
            const shown = root.inOrder ? [...now, ...root.all.filter(e => !now.includes(e))] : root.all;
            return shown.map(e => ({ key: e, title: Files.nice(e), chosen: now.includes(e),
                moves: root.inOrder && now.length > 1 && now.includes(e) }));
        }
        onPicked: key => {
            const now = Array.from(root.value);
            const next = now.includes(key) ? now.filter(e => e !== key) : [...now, key];
            root.set(root.inOrder ? next : root.all.filter(e => next.includes(e)));
        }
        onOrdered: keys => root.set(keys)
    }
}

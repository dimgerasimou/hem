// SPDX-License-Identifier: GPL-3.0-or-later
// Any of a few, in the order they were picked.

import QtQuick

OptionControl {
    id: root
    implicitWidth: room
    implicitHeight: chips.height

    Chips {
        id: chips
        width: root.room
        words: {
            const now = Array.from(root.value);
            return [...now, ...root.option.schema.items.enum.filter(e => !now.includes(e))]
                .map(e => ({ key: e, title: Files.nice(String(e)), chosen: now.includes(e) }));
        }
        onPicked: key => {
            const now = Array.from(root.value);
            root.set(now.includes(key) ? now.filter(e => e !== key) : [...now, key]);
        }
    }
}

// SPDX-License-Identifier: GPL-3.0-or-later
// One of the things that take turns in the island: one is gone before the next
// one comes.

import QtQuick

Item {
    id: piece

    required property var bar
    required property bool on
    // What can't be seen should not be visible either: Qt gives the mouse to the
    // topmost HoverHandler, also to one that is disabled.
    readonly property bool there: on || opacity > 0

    opacity: 0
    states: State {
        name: "on"
        when: piece.on
        PropertyChanges { piece.opacity: 1 }
    }
    transitions: [
        Transition {
            to: "on"
            enabled: !piece.bar.still
            SequentialAnimation {
                PauseAnimation { duration: 90 }
                NumberAnimation { property: "opacity"; duration: 180; easing.type: Easing.OutQuad }
            }
        },
        Transition {
            from: "on"
            enabled: !piece.bar.still
            NumberAnimation { property: "opacity"; duration: 90 }
        }
    ]
}

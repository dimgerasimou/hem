// SPDX-License-Identifier: GPL-3.0-or-later
// A number without an end, to type or to change step by step.

import QtQuick
import qs.config

OptionControl {
    id: root
    readonly property bool isWhole: option.schema.type === "integer"
    readonly property real step: !isWhole ? 0.1 : Math.abs(option.schema.default) >= 100 ? 10 : 1
    implicitWidth: Config.px(176)
    implicitHeight: Config.px(38)

    function by(steps) {
        const least = option.schema.minimum ?? -Infinity;
        const most = option.schema.maximum ?? Infinity;
        set(Math.max(least, Math.min(most, Math.round((value + steps * step) * 100) / 100)));
    }

    component Step: SettingsButton {
        property int way
        onPressed: root.by(way)
        Timer {
            property int count: 0
            running: parent.pressed
            interval: count === 0 ? 400 : 70
            repeat: true
            onRunningChanged: count = 0
            onTriggered: {
                count++;
                root.by(parent.way);
            }
        }
    }
    Step {
        icon: "remove"
        way: -1
    }
    SettingsField {
        x: Config.px(42)
        width: parent.width - 2 * x
        centred: true
        text: String(root.value)
        onAccepted: text => root.set(text.trim() === "" ? NaN : Number(text))
        Keys.onUpPressed: root.by(1)
        Keys.onDownPressed: root.by(-1)
    }
    Step {
        x: parent.width - width
        icon: "add"
        way: 1
    }
}

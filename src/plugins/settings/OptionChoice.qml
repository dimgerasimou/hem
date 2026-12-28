// SPDX-License-Identifier: GPL-3.0-or-later
// One of a few. Many of them go over several lines.

import QtQuick
import qs.common
import qs.config
import qs.panels

OptionControl {
    id: root
    readonly property var all: option.schema.enum
    readonly property real each: Math.max(...all.map(e => letters.advanceWidth(word(e)))) + Config.px(42)
    readonly property bool fits: each * all.length + Config.px(8) <= Math.min(room, Config.px(460))

    // the name of a plugin stays as it is
    function word(e) {
        return option.schema.from && e !== "auto" ? e : Files.nice(String(e));
    }

    implicitWidth: shown.width
    implicitHeight: shown.height
    activeFocusOnTab: fits
    Keys.onLeftPressed: go(-1)
    Keys.onRightPressed: go(1)
    function go(by) {
        const to = all[all.indexOf(value) + by];
        if (to !== undefined)
            set(to);
    }

    FontMetrics {
        id: letters
        font.family: Config.hem.font
        font.pixelSize: Config.px(13)
        font.weight: Font.DemiBold
    }
    Loader {
        id: shown
        sourceComponent: root.fits ? together : apart
    }
    Component {
        id: together
        PanelSwitch {
            width: root.each * root.all.length + Config.px(8)
            height: Config.px(38)
            choices: root.all.map(e => ({ key: String(e), icon: "", title: word(e) }))
            chosen: String(root.value)
            focused: root.activeFocus ? at : -1
            onPicked: key => root.set(root.all.find(e => String(e) === key))
        }
    }
    Component {
        id: apart
        Chips {
            width: root.room
            words: root.all.map(e => ({ key: e, title: word(e), chosen: e === root.value }))
            onPicked: key => root.set(key)
        }
    }
}

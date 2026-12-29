// SPDX-License-Identifier: GPL-3.0-or-later
// A level to drag or scroll, with its icon, name and percent on it. A click on
// the icon is for muting.

import QtQuick
import qs.common
import qs.config

Item {
    id: slider

    property string icon
    property string text
    property int value                  // in percent
    property int max: 100
    property bool muted: false
    property string says: String(shown)  // at its end
    property int step: Config.controls.volume.step      // of the mouse wheel
    signal moved(percent: int)
    signal iconClicked()

    property int dragged: -1            // what the mouse says, before it is done
    readonly property int shown: dragged >= 0 ? dragged : value

    implicitHeight: Config.px(38)

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Qt.alpha(Config.theme.text, 0.1)
    }
    Face { color: Config.theme.text }

    // the filled part, with the same on it in another colour
    Item {
        width: slider.height + (slider.width - slider.height) * Math.min(1, slider.shown / slider.max)
        height: parent.height
        clip: true
        Behavior on width {
            enabled: slider.dragged < 0 && slider.visible
            NumberAnimation { duration: 90; easing.type: Easing.OutQuad }
        }
        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: slider.muted ? Qt.tint(Config.theme.background, Qt.alpha(Config.theme.text, 0.4)) : Config.theme.accent
        }
        Face { color: Config.theme.background }
    }

    component Face: Item {
        id: face
        property color color
        width: slider.width
        height: slider.height

        Icon {
            x: (slider.height - width) / 2
            anchors.verticalCenter: parent.verticalCenter
            name: slider.icon
            color: face.color
            font.pixelSize: Config.px(20)
        }
        Label {
            x: slider.height + Config.px(6)
            width: slider.width - x - Config.px(52)
            anchors.verticalCenter: parent.verticalCenter
            text: slider.text
            color: face.color
            elide: Text.ElideRight
            font.pixelSize: Config.px(14)
        }
        Label {
            anchors {
                right: parent.right
                rightMargin: Config.px(14)
                verticalCenter: parent.verticalCenter
            }
            text: slider.says
            color: face.color
            font.pixelSize: Config.px(14)
            font.features: ({ "tnum": 1 })
        }
    }

    MouseArea {
        anchors.fill: parent
        function level(x) {
            return Math.round(Math.max(0, Math.min(1, (x - slider.height / 2) / (slider.width - slider.height))) * slider.max);
        }
        property bool onIcon: false
        preventStealing: true
        onPressed: event => {
            onIcon = event.x < slider.height;
            if (!onIcon)
                move(event.x);
        }
        onPositionChanged: event => {
            // from the icon it takes a real pull
            if (onIcon && event.x > slider.height * 1.3)
                onIcon = false;
            if (!onIcon)
                move(event.x);
        }
        onReleased: {
            if (onIcon)
                slider.iconClicked();
            settle.restart();
        }
        function move(x) {
            settle.stop();
            slider.dragged = level(x);
            slider.moved(slider.dragged);
        }

        WheelSteps { id: steps }
        onWheel: event => {
            const by = steps.of(event) * slider.step;
            if (by !== 0)
                slider.moved(Math.max(0, Math.min(slider.max, slider.shown + by)));
        }
    }

    // until the real level has followed
    Timer {
        id: settle
        interval: 200
        onTriggered: slider.dragged = -1
    }
}

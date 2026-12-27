// SPDX-License-Identifier: GPL-3.0-or-later
// What the popup says: an icon, then text, a bar with its percent, or both,
// lying, standing or in a square.

import QtQuick
import QtQuick.Layouts
import qs.common
import qs.config

Item {
    id: root

    required property var content
    required property string style      // "pill", "vertical" or "square"
    property bool live: false           // it shows now
    property int thickness: Config.px(52)

    readonly property string icon: content.icon ?? ""
    readonly property string text: content.text ?? ""
    readonly property int value: content.value ?? -1
    readonly property bool hasValue: value >= 0
    readonly property bool upright: hasValue && text === ""     // it can stand

    // end to end of a popup with a bar
    readonly property int length: Config.px(Config.popup.width || { pill: 344, vertical: 240, square: 190 }[style])
    readonly property int pillWidth: {
        const label = text === "" ? 0 : Math.min(measure.implicitWidth, Config.px(420)) + Config.px(14);
        const width = Config.px(68) + Math.ceil(label);
        return hasValue ? Math.max(length, width + Config.px(158)) : width;
    }
    readonly property size wanted: ({
        pill: Qt.size(pillWidth, thickness),
        vertical: Qt.size(thickness, length),
        square: Qt.size(length, length)
    })[style]

    Label {
        id: measure
        visible: false
        text: root.text
    }

    // It has its size at once and what it is in opens or closes around it, but a
    // bar grows along.
    Loader {
        id: layout
        x: (root.width - width) / 2
        y: (root.height - height) / 2
        width: root.style === "pill" && root.hasValue ? Math.min(root.width, root.wanted.width) : root.wanted.width
        height: root.wanted.height
        opacity: root.content.faded ? 0.5 : 1
        sourceComponent: ({ pill: pill, vertical: vertical, square: square })[root.style]
    }

    // something else to show fades in
    readonly property string shape: `${style} ${text} ${hasValue}`
    onShapeChanged: if (live) swap.restart()
    NumberAnimation {
        id: swap
        target: layout.item
        property: "opacity"
        from: 0
        to: 1
        duration: 220
        easing.type: Easing.OutQuad
    }

    Component {
        id: pill
        Item {
            RowLayout {
                anchors {
                    fill: parent
                    leftMargin: Config.px(22)
                    rightMargin: Config.px(22)
                }
                spacing: Config.px(14)

                Icon {
                    name: root.icon
                    font.pixelSize: Config.px(22)
                    Layout.preferredWidth: Config.px(24)
                }
                Label {
                    visible: text !== ""
                    text: root.text
                    elide: Text.ElideRight
                    Layout.maximumWidth: Config.px(420)
                }
                Bar {
                    visible: root.hasValue
                    implicitWidth: Config.px(100)
                    implicitHeight: Config.px(6)
                    Layout.fillWidth: true
                }
                Percent {
                    visible: root.hasValue
                    horizontalAlignment: Text.AlignRight
                    Layout.preferredWidth: Config.px(30)
                }
            }
        }
    }

    Component {
        id: vertical
        Item {
            ColumnLayout {
                anchors {
                    fill: parent
                    topMargin: Config.px(18)
                    bottomMargin: Config.px(18)
                }
                spacing: Config.px(12)

                Percent {
                    Layout.alignment: Qt.AlignHCenter
                }
                Bar {
                    implicitWidth: Config.px(6)
                    Layout.fillHeight: true
                    Layout.alignment: Qt.AlignHCenter
                }
                Icon {
                    name: root.icon
                    font.pixelSize: Config.px(22)
                    Layout.alignment: Qt.AlignHCenter
                }
            }
        }
    }

    Component {
        id: square
        Item {
            Icon {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -Config.px(root.hasValue && root.text !== "" ? 26 : 16)
                name: root.icon
                font.pixelSize: Config.px(72)
            }
            ColumnLayout {
                anchors {
                    left: parent.left
                    right: parent.right
                    bottom: parent.bottom
                    margins: Config.px(20)
                }
                spacing: Config.px(12)

                Label {
                    text: [root.text, root.hasValue ? root.value : ""].filter(t => t !== "").join(" · ")
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Bar {
                    visible: root.hasValue
                    implicitHeight: Config.px(6)
                    Layout.fillWidth: true
                }
            }
        }
    }

    component Percent: Label {
        text: root.value
        font.features: ({ "tnum": 1 })
    }

    // Fills from the left, or from the bottom when it is taller than wide.
    component Bar: Rectangle {
        id: bar
        readonly property bool upright: height > width
        property real part: Math.min(1, root.value / (root.content.max ?? 100))
        Behavior on part {
            enabled: root.live
            NumberAnimation { duration: 90; easing.type: Easing.OutQuad }
        }
        radius: Math.min(width, height) / 2
        color: Qt.alpha(Config.theme.surface, 0.8)

        Rectangle {
            anchors.bottom: parent.bottom
            width: bar.upright ? bar.width : Math.max(bar.height, bar.width * bar.part)
            height: bar.upright ? Math.max(bar.width, bar.height * bar.part) : bar.height
            radius: bar.radius
            visible: root.value > 0
            color: Config.theme.accent
        }
    }
}

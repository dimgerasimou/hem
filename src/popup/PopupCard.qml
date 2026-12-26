// SPDX-License-Identifier: GPL-3.0-or-later
// The popup on one monitor: an icon, then text, a bar with its percent, or
// both, lying, standing or in a square. It takes no clicks. The
// compositor moves or fades it in and out.

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.config

PanelWindow {
    id: window

    required property var content
    readonly property string icon: content.icon ?? ""
    readonly property string text: content.text ?? ""
    readonly property int value: content.value ?? -1
    readonly property bool hasValue: value >= 0
    readonly property string style: Config.popup.style === "pill" && Placement.isVertical(Config.popup)
        && hasValue && text === "" ? "vertical" : Config.popup.style

    // end to end of a popup with a bar
    readonly property int length: Config.px(Config.popup.width || { pill: 344, vertical: 240, square: 190 }[style])
    readonly property int pillWidth: {
        const label = text === "" ? 0 : Math.min(measure.implicitWidth, Config.px(420)) + Config.px(14);
        const width = Config.px(68) + Math.ceil(label);
        return hasValue ? Math.max(length, width + Config.px(158)) : width;
    }

    // The size of the popup. The window keeps its own while it shows, because
    // the compositor can't resize it smoothly: it has room for any popup, but
    // none towards the edge it slides from, which would only be a longer way.
    readonly property size wanted: ({
        pill: Qt.size(pillWidth, Config.px(52)),
        vertical: Qt.size(Config.px(52), length),
        square: Qt.size(length, length)
    })[style]
    readonly property string entrance: Placement.entrance(Config.popup)
    readonly property int room: Math.max(length, Config.px(660))
    property size _size
    onWantedChanged: resize()
    onRoomChanged: resize()
    onEntranceChanged: resize()
    onVisibleChanged: resize()

    function resize() {
        const roomy = ["left", "right"].includes(entrance) ? Qt.size(0, room) : Qt.size(room, 0);
        const now = visible ? _size : Qt.size(0, 0);
        _size = Qt.size(Math.max(wanted.width, roomy.width, now.width), Math.max(wanted.height, roomy.height, now.height));
    }

    Label {
        id: measure
        visible: false
        text: window.text
    }

    anchors {
        top: Placement.at(Config.popup, "top")
        bottom: Placement.at(Config.popup, "bottom")
        left: Placement.at(Config.popup, "left")
        right: Placement.at(Config.popup, "right")
    }
    margins {
        top: Config.popup.distance
        bottom: Config.popup.distance
        left: Config.popup.distance
        right: Config.popup.distance
    }
    implicitWidth: _size.width
    implicitHeight: _size.height
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "hem-popup"
    BackgroundEffect.blurRegion: Config.hem.blur ? blur : null

    Region {
        id: blur
        item: card
        radius: card.radius
    }

    component Side: Spring {
        still: !window.visible
        stiffness: 320
    }
    Side {
        id: cardWidth
        target: window.wanted.width
    }
    Side {
        id: cardHeight
        target: window.wanted.height
    }

    Glass {
        id: card
        // from the edge it is at, or from the middle; whole pixels at rest
        x: Placement.at(Config.popup, "left") ? 0
            : Placement.at(Config.popup, "right") ? window.width - width
            : Math.round((window.width - cardWidth.target) / 2) + (cardWidth.target - width) / 2
        y: Placement.at(Config.popup, "top") ? 0
            : Placement.at(Config.popup, "bottom") ? window.height - height
            : Math.round((window.height - cardHeight.target) / 2) + (cardHeight.target - height) / 2
        width: cardWidth.value
        height: cardHeight.value
        radius: window.style === "square" ? Config.px(28) : Math.min(width, height) / 2
        clip: true

        // It has its size at once and the card opens or closes around it, but a
        // bar grows along.
        Loader {
            id: layout
            x: (card.width - width) / 2
            y: (card.height - height) / 2
            width: window.style === "pill" && window.hasValue ? Math.min(card.width, window.wanted.width) : window.wanted.width
            height: window.wanted.height
            opacity: window.content.faded ? 0.5 : 1
            sourceComponent: ({ pill: pill, vertical: vertical, square: square })[window.style]
        }
    }

    // something else to show fades in
    readonly property string shape: `${style} ${text} ${hasValue}`
    onShapeChanged: if (visible) swap.restart()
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
                    name: window.icon
                    font.pixelSize: Config.px(22)
                    Layout.preferredWidth: Config.px(24)
                }
                Label {
                    visible: text !== ""
                    text: window.text
                    elide: Text.ElideRight
                    Layout.maximumWidth: Config.px(420)
                }
                Bar {
                    visible: window.hasValue
                    implicitWidth: Config.px(100)
                    implicitHeight: Config.px(6)
                    Layout.fillWidth: true
                }
                Percent {
                    visible: window.hasValue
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
                    name: window.icon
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
                anchors.verticalCenterOffset: -Config.px(window.hasValue && window.text !== "" ? 26 : 16)
                name: window.icon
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
                    text: [window.text, window.hasValue ? window.value : ""].filter(t => t !== "").join(" · ")
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Bar {
                    visible: window.hasValue
                    implicitHeight: Config.px(6)
                    Layout.fillWidth: true
                }
            }
        }
    }

    component Percent: Label {
        text: window.value
        font.features: ({ "tnum": 1 })
    }

    // Fills from the left, or from the bottom when it is taller than wide.
    component Bar: Rectangle {
        id: bar
        readonly property bool upright: height > width
        property real part: Math.min(1, window.value / (window.content.max ?? 100))
        Behavior on part {
            enabled: window.visible
            NumberAnimation { duration: 90; easing.type: Easing.OutQuad }
        }
        radius: Math.min(width, height) / 2
        color: Qt.alpha(Config.theme.surface, 0.8)

        Rectangle {
            anchors.bottom: parent.bottom
            width: bar.upright ? bar.width : Math.max(bar.height, bar.width * bar.part)
            height: bar.upright ? Math.max(bar.width, bar.height * bar.part) : bar.height
            radius: bar.radius
            visible: window.value > 0
            color: Config.theme.accent
        }
    }
}

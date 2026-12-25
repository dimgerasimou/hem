// SPDX-License-Identifier: GPL-3.0-or-later
// The popup on one monitor: an icon, then text, a bar with its percent, or
// both, laid out in one of three styles. It takes no clicks. The
// compositor fades it in and out.

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.config

PanelWindow {
    id: window

    required property var content
    readonly property string icon: Icons.glyph(content.icon ?? "")
    readonly property string text: content.text ?? ""
    readonly property int value: content.value ?? -1
    readonly property bool hasValue: value >= 0
    readonly property string position: Config.popup.position
    readonly property string style: Config.popup.style === "vertical" && (text !== "" || !hasValue)
        ? "pill" : Config.popup.style

    // end to end of a popup with a bar
    readonly property int length: Config.px(Config.popup.width || { pill: 344, vertical: 240, square: 190 }[style])

    anchors {
        top: position.startsWith("top")
        bottom: position.startsWith("bottom")
        left: position.endsWith("left")
        right: position.endsWith("right")
    }
    margins {
        top: Config.popup.distance
        bottom: Config.popup.distance
        left: Config.popup.distance
        right: Config.popup.distance
    }
    implicitWidth: card.width
    implicitHeight: card.height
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

    Rectangle {
        id: card
        width: layout.item?.implicitWidth ?? 0
        height: layout.item?.implicitHeight ?? 0
        radius: window.style === "square" ? Config.px(28) : Math.min(width, height) / 2
        color: Qt.alpha(Config.theme.background, Config.theme.opacity)
        border.color: Config.theme.border
        border.width: Config.theme.border_width

        Loader {
            id: layout
            anchors.fill: parent
            opacity: window.content.faded ? 0.5 : 1
            sourceComponent: ({ pill: pill, vertical: vertical, square: square })[window.style]
        }
    }

    Component {
        id: pill
        Item {
            implicitWidth: window.hasValue ? Math.max(window.length, row.implicitWidth + Config.px(44))
                : row.implicitWidth + Config.px(44)
            implicitHeight: Config.px(52)

            RowLayout {
                id: row
                anchors {
                    fill: parent
                    leftMargin: Config.px(22)
                    rightMargin: Config.px(22)
                }
                spacing: Config.px(14)

                Icon {
                    size: 22
                    Layout.preferredWidth: Config.px(24)
                }
                Label {
                    visible: text !== ""
                    text: window.text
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
            implicitWidth: Config.px(52)
            implicitHeight: window.length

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
                    size: 22
                    Layout.alignment: Qt.AlignHCenter
                }
            }
        }
    }

    Component {
        id: square
        Item {
            implicitWidth: window.length
            implicitHeight: window.length

            Icon {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -Config.px(window.hasValue && window.text !== "" ? 26 : 16)
                size: 72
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

    component Icon: Text {
        property int size
        text: window.icon
        color: Config.theme.text
        font.family: Config.hem.icon_font
        font.pixelSize: Config.px(size)
        horizontalAlignment: Text.AlignHCenter
    }

    component Label: Text {
        color: Config.theme.text
        elide: Text.ElideRight
        textFormat: Text.PlainText
        font.family: Config.hem.font
        font.pixelSize: Config.px(15)
        font.weight: Font.DemiBold
    }

    component Percent: Label {
        text: window.value
        elide: Text.ElideNone
        font.features: ({ "tnum": 1 })
    }

    // Fills from the left, or from the bottom when it is taller than wide.
    component Bar: Rectangle {
        id: bar
        readonly property bool upright: height > width
        readonly property real part: Math.min(1, window.value / (window.content.max ?? 100))
        radius: Math.min(width, height) / 2
        color: Qt.alpha(Config.theme.surface, 0.8)

        Rectangle {
            anchors.bottom: parent.bottom
            width: bar.upright ? bar.width : Math.max(bar.height, bar.width * bar.part)
            height: bar.upright ? Math.max(bar.width, bar.height * bar.part) : bar.height
            radius: bar.radius
            visible: window.value > 0
            color: Config.theme.accent
            Behavior on width {
                enabled: window.visible && !bar.upright
                NumberAnimation { duration: 90; easing.type: Easing.OutQuad }
            }
            Behavior on height {
                enabled: window.visible && bar.upright
                NumberAnimation { duration: 90; easing.type: Easing.OutQuad }
            }
        }
    }
}

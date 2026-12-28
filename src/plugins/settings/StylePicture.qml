// SPDX-License-Identifier: GPL-3.0-or-later
// A small screen with the bar on it, in one of its styles.

import QtQuick
import qs.common
import qs.config

MouseArea {
    id: root

    required property string name
    property string edge: "top"
    property bool chosen: false

    // each { at, length, thick, away, corners }, along the edge, in parts of the screen
    readonly property var parts: ({
        pills: [{ at: 0.04, length: 0.22 }, { at: 0.36, length: 0.28 }, { at: 0.74, length: 0.22 }],
        center: [{ at: 0.18, length: 0.64 }],
        island: [{ at: 0.32, length: 0.36, thick: 1.35 }],
        notch: [{ at: 0.28, length: 0.44, thick: 1.35, away: 0 }],
        full: [{ at: 0, length: 1, away: 0, corners: 0 }]
    })[name] ?? []
    readonly property bool stands: edge === "left" || edge === "right"

    height: Config.px(96)
    hoverEnabled: true
    activeFocusOnTab: true
    Keys.onSpacePressed: clicked(null)
    Keys.onReturnPressed: clicked(null)

    Rectangle {
        anchors.fill: parent
        radius: Config.px(16)
        color: Qt.alpha(Config.theme.text, root.containsMouse ? 0.12 : 0.06)
        border.color: root.activeFocus ? Config.theme.text : Config.theme.accent
        border.width: root.activeFocus || root.chosen ? 2 : 0
    }
    Rectangle {
        id: screen
        x: Config.px(8)
        y: x
        width: parent.width - 2 * x
        height: Config.px(58)
        radius: Config.px(9)
        color: Qt.alpha(Config.theme.text, 0.14)
        clip: true

        Repeater {
            model: root.parts
            Rectangle {
                required property var modelData
                readonly property real thick: Config.px(8) * (modelData.thick ?? 1)
                readonly property real away: modelData.away ?? Config.px(5)
                readonly property real side: root.stands ? screen.height : screen.width
                readonly property real far: (root.stands ? screen.width : screen.height) - thick - away
                readonly property real across: root.edge === "right" || root.edge === "bottom" ? far : away
                readonly property bool flat: away === 0
                readonly property real round: flat ? modelData.corners ?? Config.px(5) : thick / 2
                x: root.stands ? across : modelData.at * side
                y: root.stands ? modelData.at * side : across
                width: root.stands ? thick : modelData.length * side
                height: root.stands ? modelData.length * side : thick
                color: root.chosen ? Config.theme.accent : Qt.alpha(Config.theme.text, 0.55)
                topLeftRadius: flat && (root.edge === "top" || root.edge === "left") ? 0 : round
                topRightRadius: flat && (root.edge === "top" || root.edge === "right") ? 0 : round
                bottomLeftRadius: flat && (root.edge === "bottom" || root.edge === "left") ? 0 : round
                bottomRightRadius: flat && (root.edge === "bottom" || root.edge === "right") ? 0 : round
            }
        }
    }
    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        y: screen.y + screen.height + Config.px(6)
        text: Files.nice(root.name)
        font.pixelSize: Config.px(13)
    }
}

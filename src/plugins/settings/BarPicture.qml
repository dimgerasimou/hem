// SPDX-License-Identifier: GPL-3.0-or-later
// The bar, in one of its styles.

import QtQuick
import qs.config

StylePicture {
    id: root

    property string edge: "top"

    // each { at, length, thick, away, corners }, along the edge, in parts of the screen
    readonly property var parts: ({
        pills: [{ at: 0.04, length: 0.22 }, { at: 0.36, length: 0.28 }, { at: 0.74, length: 0.22 }],
        center: [{ at: 0.18, length: 0.64 }],
        island: [{ at: 0.32, length: 0.36, thick: 1.35 }],
        notch: [{ at: 0.28, length: 0.44, thick: 1.35, away: 0 }],
        full: [{ at: 0, length: 1, away: 0, corners: 0 }]
    })[name] ?? []
    readonly property bool stands: edge === "left" || edge === "right"

    Repeater {
        model: root.parts
        Rectangle {
            required property var modelData
            readonly property real thick: Config.px(8) * (modelData.thick ?? 1)
            readonly property real away: modelData.away ?? Config.px(5)
            readonly property real side: root.stands ? root.screen.height : root.screen.width
            readonly property real far: (root.stands ? root.screen.width : root.screen.height) - thick - away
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

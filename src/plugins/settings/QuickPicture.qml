// SPDX-License-Identifier: GPL-3.0-or-later
// The quick settings, in one of their styles.

import QtQuick
import qs.common
import qs.config

StylePicture {
    id: root

    // each { x, y, width, height, strong, faint }, in a panel 76 wide; as round as it can be
    readonly property var parts: {
        const small = [0, 1, 2, 3];
        return ({
            tiles: [{ width: 36, height: 13, strong: true }, { x: 40, width: 36, height: 13 },
                ...small.map(i => ({ x: i * 20, y: 17, width: 16, height: 14, strong: i === 1 })),
                { y: 35, width: 76, height: 8 }],
            round: [{ width: 13, height: 13, strong: true }, { x: 16, y: 5, width: 16, height: 4 },
                { x: 40, width: 13, height: 13 }, { x: 56, y: 5, width: 16, height: 4 },
                ...small.map(i => ({ x: 2 + i * 20, y: 18, width: 13, height: 13, strong: i === 1 })),
                { y: 36, width: 76, height: 7 }],
            cards: [{ width: 76, height: 13, faint: true }, { x: 3, y: 2, width: 9, height: 9, strong: true }, { x: 41, y: 2, width: 9, height: 9 },
                { y: 16, width: 76, height: 14, faint: true }, ...small.map(i => ({ x: 5 + i * 19, y: 18.5, width: 9, height: 9, strong: i === 1 })),
                { y: 33, width: 76, height: 11, faint: true }, { x: 3, y: 36, width: 70, height: 5 }]
        })[name] ?? [];
    }

    Rectangle {
        anchors.fill: panel
        anchors.margins: -Config.px(6)
        radius: Config.px(9)
        color: Qt.alpha(Config.theme.background, 0.5)
    }
    Item {
        id: panel
        width: Config.px(76)
        height: Config.px(44)
        x: Math.round((parent.width - width) / 2)
        y: Math.round((parent.height - height) / 2)
        Repeater {
            model: root.parts
            Rectangle {
                required property var modelData
                x: Config.px(modelData.x ?? 0)
                y: Config.px(modelData.y ?? 0)
                width: Config.px(modelData.width)
                height: Config.px(modelData.height)
                radius: Math.min(height / 2, Config.px(5))
                color: modelData.strong && root.chosen ? Config.theme.accent
                    : Qt.alpha(Config.theme.text, modelData.strong ? 0.75 : modelData.faint ? 0.14 : 0.3)
            }
        }
    }
}

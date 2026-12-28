// SPDX-License-Identifier: GPL-3.0-or-later
// The picture of a window, or the icon of its program while there is none.

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.common
import qs.config
import qs.plugins

ClippingRectangle {
    id: root

    required property var entry     // as in Compositor.windowsOn
    property bool chosen: false
    readonly property bool shown: picture.hasContent
    readonly property string app: entry?.app ?? ""
    readonly property string icon: Quickshell.iconPath(DesktopEntries.heuristicLookup(app)?.icon || app || "?", true)

    radius: Config.px(10)
    color: Config.theme.surface

    IconImage {
        id: large
        anchors.centerIn: parent
        visible: !root.shown && root.icon !== ""
        implicitSize: Math.min(Config.px(64), root.width / 2, root.height / 2)
        source: root.icon
    }
    Icon {
        anchors.centerIn: parent
        visible: !root.shown && root.icon === ""
        name: "web_asset"
        color: Qt.alpha(Config.theme.text, 0.5)
        font.pixelSize: Math.max(1, large.implicitSize)
    }
    ScreencopyView {
        id: picture
        anchors.fill: parent
        captureSource: root.entry?.picture ?? null
        live: Plugins.options.overview.live === "all" || Plugins.options.overview.live === "chosen" && root.chosen
    }
}

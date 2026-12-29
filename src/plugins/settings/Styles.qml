// SPDX-License-Identifier: GPL-3.0-or-later
// The styles of a file, as pictures next to each other.

import QtQuick
import qs.config

Grid {
    id: root

    required property var file
    property alias picture: pictures.delegate
    readonly property int each: Math.floor((width - (columns - 1) * spacing) / columns)

    readonly property var _schema: file.schema.properties.style
    function pick(style) {
        Files.set({ file, path: ["style"], schema: _schema }, style);
    }

    columns: Math.min(_schema.enum.length, Math.floor((width + spacing) / (Config.px(110) + spacing)))
    spacing: Config.px(10)
    bottomPadding: Config.px(8)

    Repeater {
        id: pictures
        model: root._schema.enum
    }
}

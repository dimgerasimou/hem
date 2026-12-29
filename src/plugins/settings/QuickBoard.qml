// SPDX-License-Identifier: GPL-3.0-or-later
// The top of the page of the quick settings: their style as pictures, and their
// parts to drag around, row by row.

import QtQuick
import qs.common
import qs.config
import "arrange.js" as Arrange

Column {
    id: root

    required property var file          // that of the quick settings
    property string chosen: "wifi"      // the part whose options show below

    spacing: Config.px(8)

    Styles {
        id: styles
        width: parent.width
        file: root.file
        picture: QuickPicture {
            required property string modelData
            width: styles.each
            name: modelData
            chosen: modelData === root.file.values.style
            onClicked: styles.pick(modelData)
        }
    }

    Label { text: "What is in it" }
    Label {
        width: parent.width
        text: "Drag to move: next to another to share its row, or between two rows for one of its own. One or two in a row are wide, three or more are small, and next to a slider only the icon shows."
        wrapMode: Text.Wrap
        opacity: 0.65
        font.pixelSize: Config.px(13)
        font.weight: Font.Medium
    }

    Board {
        width: parent.width
        // an empty row to drop into, if there is nothing else
        places: (root.file.values.rows.length > 0 ? Array.from(root.file.values.rows, row => Array.from(row)) : [[]])
            .map((entries, i) => ({ key: `row ${i + 1}`, entries }))
        all: Files.parts.map(p => p.name)
        itemOf: name => Files.part(name)
        chosen: root.chosen
        target: Arrange.rowTarget
        moved: Arrange.rowMoved
        toOther: Arrange.toOtherRow
        onPicked: name => root.chosen = name
        onSaved: next => Files.setRows(next.filter(p => p.key !== "").map(p => plain(p.entries)))
        onAdded: name => {
            Files.addOwn(name);
            Files.putInQuick(`custom.${name}`);
            root.chosen = `custom.${name}`;
        }
    }
}

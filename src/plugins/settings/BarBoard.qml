// SPDX-License-Identifier: GPL-3.0-or-later
// The top of the page of the bar: its style as pictures, and its items to drag
// around.

import QtQuick
import qs.common
import qs.config

Column {
    id: root

    required property var file          // that of the bar
    property string chosen: "clock"     // the item whose options show below
    readonly property string style: file.values.style
    readonly property var _properties: file.schema.properties[style].properties

    spacing: Config.px(8)

    Styles {
        id: styles
        width: parent.width
        file: root.file
        picture: BarPicture {
            required property string modelData
            width: styles.each
            name: modelData
            edge: root.file.values.position
            chosen: modelData === root.style
            onClicked: styles.pick(modelData)
        }
    }

    Label { text: "What is on it" }
    Label {
        width: parent.width
        text: "Drag to move, and drop one on another to join them. Click one to see its options."
        wrapMode: Text.Wrap
        opacity: 0.65
        font.pixelSize: Config.px(13)
        font.weight: Font.Medium
    }

    Board {
        id: board
        width: parent.width
        places: Files.barPlaces.filter(key => root._properties[key])
            .map(key => ({ key, entries: Array.from(root.file.values[root.style][key]) }))
        all: Files.items.map(i => i.name)
        itemOf: name => Files.item(name)
        titleOf: key => key === "items" ? "On it" : Files.nice(key)
        chosen: root.chosen
        onPicked: name => root.chosen = name
        onSaved: next => Files.setAll(next.filter(p => p.key !== "")
            .filter(p => JSON.stringify(p.entries) !== JSON.stringify(lists.find(l => l.key === p.key).entries))
            .map(p => ({ option: { file: root.file, path: [root.style, p.key], schema: root._properties[p.key] }, value: plain(p.entries) })))
        onAdded: name => {
            Files.addOwn(name);
            root.chosen = `custom.${name}`;
        }
    }
}

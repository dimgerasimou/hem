// SPDX-License-Identifier: GPL-3.0-or-later
// The entries, one below the other.

import QtQuick
import qs.common
import qs.config

ListView {
    id: list

    required property var launcher
    required property int row

    model: visible ? launcher.entries.length : 0
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    onMovementStarted: scroll.settle()

    // moves along when the choice leaves it
    function show(index) {
        const now = scroll.running ? scroll.target : contentY;
        const wanted = Math.max((index + 1) * row - height, Math.min(index * row, now));
        if (!scroll.running)
            scroll.value = contentY;
        scroll.target = wanted;
    }
    Spring {
        id: scroll
        still: list.launcher.still
        stiffness: 500
        onValueChanged: if (running || still) list.contentY = value
    }

    Highlight {
        id: highlight
        parent: list.contentItem
        visible: list.count > 0
        motion: list.launcher
        vertical: true
        from: list.launcher.at * list.row
        length: list.row
        thickness: list.width
        corner: Config.px(14)
    }

    // these go with the highlight
    component Choice: MouseArea {
        property string icon
        parent: list.contentItem
        z: 2
        opacity: highlight.strength
        y: highlight.middle - height / 2
        width: Config.px(34)
        height: list.row
        Icon {
            anchors.fill: parent
            name: parent.icon
            color: Config.theme.background
            font.pixelSize: Config.px(20)
        }
    }
    Choice {
        id: remove
        icon: "delete"
        visible: !!list.launcher.chosen?.remove && !list.launcher.chosen.pinned
        x: list.width - width - Config.px(6)
        onClicked: list.launcher.chosen.remove()
    }
    Choice {
        id: pin
        icon: list.launcher.chosen?.pinned ? "keep_off" : "keep"
        visible: !!list.launcher.chosen?.pin
        x: remove.x - (remove.visible ? width : 0)
        onClicked: list.launcher.chosen.pin()
    }

    delegate: MouseArea {
        id: line

        required property int index
        readonly property var entry: list.launcher.entries[index] ?? ({ title: "" })
        readonly property bool asking: list.launcher.asking !== null && list.launcher.asking.key === entry.key
        readonly property color ink: highlight.tint((index + 0.5) * list.row, list.row * 0.2,
            Config.theme.text, Config.theme.background)
        readonly property real end: width - (entry.remove ? remove.width * (entry.pin && !entry.pinned ? 2 : 1) + Config.px(6) : Config.px(14))
        readonly property bool pictured: picture.status === Image.Ready || clip.status === Image.Ready

        width: list.width
        height: list.row
        hoverEnabled: true
        // moving chooses, so a pointer that was already there doesn't
        onPositionChanged: list.launcher.select(index)
        onClicked: list.launcher.choose(entry)

        Item {
            id: front
            readonly property bool wide: !!line.entry.clip
            visible: line.entry.icon !== ""
            x: Config.px(10)
            width: Config.px(wide ? 84 : 28)
            height: parent.height
            Icon {
                visible: !line.pictured
                anchors.fill: parent
                name: line.entry.icon ?? ""
                color: line.ink
                font.pixelSize: Config.px(22)
            }
            Image {
                id: picture
                anchors.centerIn: parent
                width: Config.px(28)
                height: width
                sourceSize: Qt.size(2 * width, 2 * height)
                asynchronous: true
                source: Launch.picture(line.entry.app)
            }
            ClipPicture {
                id: clip
                anchors.centerIn: parent
                width: parent.width
                height: list.row - Config.px(12)
                clip: line.entry.clip ?? ""
            }
        }
        Text {
            id: title
            x: front.visible ? front.x + front.width + Config.px(12) : Config.px(14)
            width: (note.text === "" ? line.end : note.x - Config.px(12)) - x
            anchors.verticalCenter: parent.verticalCenter
            text: line.asking ? line.entry.question : marked(line.entry.title, line.entry.marks)
            textFormat: Text.StyledText
            color: line.ink
            elide: Text.ElideRight
            wrapMode: Text.Wrap
            maximumLineCount: list.row > Config.px(50) ? 2 : 1
            font.family: Config.hem.font
            font.pixelSize: Config.px(15)
            font.weight: Font.DemiBold

            // the letters that were typed, unless the highlight is under them
            function marked(text, marks) {
                const plain = letter => ({ "<": "&lt;", ">": "&gt;", "&": "&amp;" })[letter] ?? letter;
                const show = marks && marks.length > 0 && list.launcher.at !== line.index;
                return Array.from({ length: text.length }, (_, i) => show && marks.includes(i)
                    ? `<font color="${Config.theme.accent}">${plain(text[i])}</font>` : plain(text[i])).join("");
            }
        }
        Label {
            id: note
            anchors.verticalCenter: parent.verticalCenter
            x: line.end - width
            width: Math.min(implicitWidth, line.width * 0.45)
            text: line.asking ? "" : line.entry.note ?? ""
            color: line.ink
            opacity: 0.65
            elide: Text.ElideRight
            font.pixelSize: Config.px(13)
        }
    }
}

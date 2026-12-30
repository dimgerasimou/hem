// SPDX-License-Identifier: GPL-3.0-or-later
// An option: its name, what it is for, and something to change it with.

import QtQuick
import qs.common
import qs.config

Item {
    id: root

    required property var option        // as in Files
    property bool whole: false
    property bool line: true
    readonly property string key: option.path[option.path.length - 1]
    readonly property var value: Files.value(option)
    readonly property bool isSet: Files.isSet(option)

    readonly property string kind: {
        const s = option.schema;
        if (s.type === "object")
            return "Map";
        if (s.type === "boolean")
            return "Switch";
        if (s.enum)
            return "Choice";
        if (s.choices)
            return "Listed";
        if (s.type === "number" || s.type === "integer")
            return (s.maximum - s.minimum) / (s.step ?? 1) <= 1000 ? "Slider" : "Steps";
        if (s.type === "array")
            return s.items.enum ? "Picks" : ["string", "integer", "number"].includes(s.items.type) && !s.items.anyOf ? "Words" : "Raw";
        return "Text";
    }
    readonly property bool wide: width < Config.px(520) && kind !== "Switch" || ["Map", "Picks", "Words", "Raw", "Listed"].includes(kind)
        || kind === "Choice" && choices > width * 0.55
    // about as wide as all choices next to each other
    readonly property real choices: kind !== "Choice" ? 0
        : option.schema.enum.length * (Math.max(...option.schema.enum.map(e => String(e).length)) * Config.px(7.5) + Config.px(42))
    readonly property int edge: Config.px(16)

    implicitHeight: (wide ? words.height + Config.px(10) + control.height : Math.max(words.height, control.height)) + Config.px(26)

    Rectangle {
        visible: root.line
        x: root.edge
        width: parent.width - 2 * x
        height: 1
        color: Qt.alpha(Config.theme.text, 0.08)
    }

    Column {
        id: words
        x: root.edge
        y: root.wide ? Config.px(13) : Math.round((parent.height - height) / 2)
        width: parent.width - 2 * x - (root.wide ? 0 : control.width + Config.px(22))
        spacing: Config.px(2)

        Row {
            spacing: Config.px(6)
            Label {
                id: title
                text: (root.whole ? root.option.path : [root.key]).map(k => root.option.own ? k : root.option.title ?? Files.nice(k)).join("  ›  ")
                font.pixelSize: Config.px(14)
            }
            MouseArea {
                visible: root.isSet && root.kind !== "Map" && !root.option.own && !(root.option.inEntry && Files.isLast(root.option))
                width: Config.px(22)
                height: title.height
                hoverEnabled: true
                activeFocusOnTab: visible
                onClicked: Files.change(root.option, undefined)
                Keys.onReturnPressed: clicked(null)
                Keys.onSpacePressed: clicked(null)
                Rectangle {
                    anchors.centerIn: parent
                    width: Config.px(22)
                    height: width
                    radius: width / 2
                    color: Qt.alpha(Config.theme.text, parent.containsMouse || parent.activeFocus ? 0.15 : 0)
                }
                Icon {
                    anchors.centerIn: parent
                    name: "undo"
                    color: Config.theme.accent
                    font.pixelSize: Config.px(16)
                }
                onContainsMouseChanged: usual.shown = containsMouse
            }
            Label {
                id: usual
                property bool shown: false
                visible: shown
                anchors.verticalCenter: parent.verticalCenter
                text: `back to ${root.option.usual ?? JSON.stringify(root.option.schema.default)}`
                opacity: 0.6
                font.pixelSize: Config.px(12)
            }
        }
        Label {
            visible: text !== ""
            width: parent.width
            text: (root.option.schema.description ?? "").replace(/`/g, "")
            wrapMode: Text.Wrap
            opacity: 0.62
            font.pixelSize: Config.px(12)
            font.weight: Font.Medium
        }
        Label {
            visible: text !== ""
            width: parent.width
            text: control.item?.mistake ?? ""
            wrapMode: Text.Wrap
            color: Config.theme.error
            font.pixelSize: Config.px(12)
        }
    }

    Loader {
        id: control
        x: root.wide ? root.edge : parent.width - root.edge - width
        y: root.wide ? words.y + words.height + Config.px(10) : Math.round((parent.height - height) / 2)
        Component.onCompleted: setSource(`Option${root.kind}.qml`, {
            option: root.option,
            room: Qt.binding(() => root.width - 2 * root.edge)
        })
    }
}

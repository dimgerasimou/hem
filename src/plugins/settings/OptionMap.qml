// SPDX-License-Identifier: GPL-3.0-or-later
// Entries with names of the user's own, each with a text or with options.

import QtQuick
import Quickshell
import qs.common
import qs.config

OptionControl {
    id: root
    readonly property var schema: option.schema.additionalProperties
    readonly property bool isTable: schema.type === "object"
    readonly property var names: Object.keys(value ?? {})
    implicitWidth: room
    implicitHeight: column.height

    function entry(name) {
        return { file: option.file, path: [...option.path, name], schema, own: true };
    }
    // what an entry has, with its clicks last
    function options(name) {
        const all = Files.inside(option.file, [...option.path, name], schema).map(o => Object.assign({ inEntry: true }, o));
        return [...all.filter(o => !Files.isClick(o)), ...all.filter(o => Files.isClick(o))];
    }

    Column {
        id: column
        width: root.room
        spacing: Config.px(8)

        Repeater {
            model: ScriptModel { values: root.names }
            Rectangle {
                id: card
                required property string modelData
                readonly property var option: root.entry(modelData)
                width: column.width
                height: inside.height
                radius: Config.px(14)
                color: Qt.alpha(Config.theme.text, 0.05)

                Column {
                    id: inside
                    width: parent.width
                    Item {
                        width: parent.width
                        height: Config.px(46)
                        visible: root.isTable
                        Label {
                            x: Config.px(16)
                            width: parent.width - x - Config.px(56)
                            anchors.verticalCenter: parent.verticalCenter
                            text: card.modelData
                            elide: Text.ElideMiddle
                            font.pixelSize: Config.px(14)
                        }
                    }
                    Repeater {
                        model: root.isTable ? root.options(card.modelData) : [card.option]
                        OptionRow {
                            required property var modelData
                            width: inside.width - (root.isTable ? 0 : Config.px(40))
                            option: modelData
                            line: root.isTable
                        }
                    }
                }
                SettingsButton {
                    visible: Files.isSet(card.option)
                    x: parent.width - width - Config.px(6)
                    y: root.isTable ? Config.px(4) : Math.round((parent.height - height) / 2)
                    icon: "delete"
                    onClicked: Files.change(card.option, undefined)
                }
            }
        }
        SettingsField {
            width: Math.min(root.room, Config.px(260))
            icon: "add"
            hint: "Name of a new one"
            onAccepted: text => {
                if (text === "" || root.names.includes(text))
                    return;
                const s = root.schema;
                if (root.isTable)
                    Files.change(root.options(text)[0], root.options(text)[0].schema.default);
                else
                    Files.change(root.entry(text), s.enum?.[0] ?? "");
                clear();
            }
        }
    }
}

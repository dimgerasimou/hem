// SPDX-License-Identifier: GPL-3.0-or-later
// The pixels around the mouse, much bigger, and the color of the one under it.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.common
import qs.config
import qs.services

Item {
    id: root

    required property var board
    required property real mouseX
    required property real mouseY

    readonly property int count: 11             // pixels next to each other
    readonly property int cell: Config.px(12)
    readonly property int atX: Math.floor(mouseX * board.sharp)
    readonly property int atY: Math.floor(mouseY * board.sharp)
    readonly property color color: colorAt(atX, atY)
    readonly property string text: ({
        hex: color.toString(),
        rgb: `rgb(${[color.r, color.g, color.b].map(c => Math.round(c * 255)).join(", ")})`,
        hsl: `hsl(${Math.round(Math.max(0, color.hslHue) * 360)}, ${Math.round(color.hslSaturation * 100)}%, ${Math.round(color.hslLightness * 100)}%)`
    })[board.shot.options.color]

    function copy() {
        if (!visible)
            return;
        Quickshell.execDetached(["wl-copy", text]);
        Commands.popup({ icon: "colorize", value: -1, text: `${text} copied` });
        board.shot.close();
    }

    // ---- reading them: QML can't look into a picture, but it can into a file

    property var _pixels: null          // red, green and blue of each, after the start of the file
    property int _start: 0
    property int _across: 0
    property int _down: 0
    property int _tries: 0

    function read(picture) {
        const path = `${Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"}/hem-pixels-${board.screen.name}-${_tries}.ppm`;
        if (!picture.saveToFile(path))
            return;
        file.path = path;
        const bytes = new Uint8Array(file.data());
        Quickshell.execDetached(["rm", "-f", path]);
        // "P6", how many across and down, and 255, each with a space or a line after it
        const head = [];
        let at = 0;
        while (head.length < 4) {
            let word = "";
            for (; bytes[at] > 32; at++)
                word += String.fromCharCode(bytes[at]);
            at++;
            head.push(word);
        }
        // in its first moments a window ignores the scale of the monitor
        if (Number(head[1]) < Math.floor(board.width * board.sharp) - 4 && ++_tries < 10)
            return board.look();
        _across = Number(head[1]);
        _down = Number(head[2]);
        _start = at;
        _pixels = bytes;
    }
    FileView {
        id: file
        blockLoading: true
    }

    function colorAt(x, y) {
        if (!_pixels || x < 0 || y < 0 || x >= _across || y >= _down)
            return "black";
        const at = _start + 3 * (y * _across + x);
        return Qt.rgba(_pixels[at] / 255, _pixels[at + 1] / 255, _pixels[at + 2] / 255, 1);
    }

    // ---- what shows, beside the mouse

    readonly property int gap: Config.px(22)
    visible: _pixels !== null
    width: count * cell + 2 * Config.px(4)
    height: width + Config.px(40)
    x: mouseX + gap + width > board.width ? mouseX - gap - width : mouseX + gap
    y: mouseY + gap + height > board.height ? mouseY - gap - height : mouseY + gap

    Rectangle {
        anchors.fill: parent
        radius: Config.px(18)
        color: Config.theme.background
        border.color: Config.theme.border
        border.width: Config.theme.border_width
    }
    ClippingRectangle {
        x: Config.px(4)
        y: x
        width: root.count * root.cell
        height: width
        radius: Config.px(14)
        color: "black"
        Grid {
            columns: root.count
            Repeater {
                model: root.visible ? root.count * root.count : 0
                Rectangle {
                    required property int index
                    readonly property int middle: (root.count - 1) / 2
                    width: root.cell
                    height: width
                    color: root.colorAt(root.atX + index % root.count - middle, root.atY + Math.floor(index / root.count) - middle)
                }
            }
        }
        // black and white, so one of them always shows
        Rectangle {
            anchors.centerIn: parent
            width: root.cell + 4
            height: width
            color: "transparent"
            border.color: "black"
            border.width: 1
            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                color: "transparent"
                border.color: "white"
                border.width: 1
            }
        }
    }
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.width + (Config.px(34) - height) / 2
        spacing: Config.px(8)
        Rectangle {
            visible: root.board.shot.options.color === "hex"
            anchors.verticalCenter: parent.verticalCenter
            width: Config.px(16)
            height: width
            radius: width / 2
            color: root.color
            border.color: Qt.alpha(Config.theme.text, 0.3)
            border.width: 1
        }
        Label {
            text: root.text
            font.pixelSize: Config.px(13)
            font.features: ({ "tnum": 1 })
        }
    }
}

// SPDX-License-Identifier: GPL-3.0-or-later
// A picture that was copied, taken out of cliphist when it comes into sight.

import QtQuick
import Quickshell.Io

Image {
    id: picture

    required property string clip       // its number, or ""
    onClipChanged: fetch()
    Component.onCompleted: fetch()

    asynchronous: true
    fillMode: Image.PreserveAspectCrop
    sourceSize.height: height * 2

    function fetch() {
        source = "";
        process.running = clip !== "";
    }

    Process {
        id: process
        command: ["sh", "-c", 'umask 077; mkdir -p "$1" && cd "$1" || exit; [ -e "$2" ]'
            + ' || { cliphist decode "$2" > "$2.new" && mv "$2.new" "$2"; }', "sh", Clipboard.folder, picture.clip]
        onExited: code => {
            if (code === 0)
                picture.source = `file://${Clipboard.folder}/${picture.clip}`;
        }
    }
}

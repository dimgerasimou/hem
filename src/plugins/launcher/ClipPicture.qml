// SPDX-License-Identifier: GPL-3.0-or-later
// A picture that was copied, taken out of cliphist when it comes into sight, or a
// file if it is pinned.

import QtQuick
import Quickshell.Io

Image {
    id: picture

    required property string clip       // its number, its file, or ""
    onClipChanged: fetch()
    Component.onCompleted: fetch()

    asynchronous: true
    fillMode: Image.PreserveAspectCrop
    sourceSize.height: height * 2

    function fetch() {
        const file = clip.startsWith("/");
        source = file ? `file://${clip}` : "";
        if (clip === "" || file || process.running)
            return;
        process.entry = clip;
        process.running = true;
    }

    Process {
        id: process
        property string entry: ""
        command: ["sh", "-c", 'umask 077; mkdir -p "$1" && cd "$1" || exit; [ -e "$2" ]'
            + ' || { cliphist decode "$2" > "$2.new" && mv "$2.new" "$2"; }', "sh", Clipboard.folder, entry]
        onExited: code => {
            if (entry !== picture.clip)
                picture.fetch();        // another one took its place meanwhile
            else if (code === 0)
                picture.source = `file://${Clipboard.folder}/${entry}`;
        }
    }
}

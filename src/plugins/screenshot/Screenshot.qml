// SPDX-License-Identifier: GPL-3.0-or-later
// Takes screenshots. ShotScreen is where one is chosen, on a picture of each monitor
// from when it opened, and ShotAtOnce takes one without asking.

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.plugins
import qs.services

Scope {
    id: root

    readonly property var options: Plugins.options.screenshot

    property bool open: false
    property string purpose: "picture"  // or "color" or "text", to copy what is there
    property string monitor         // the one that gets the keys
    property bool chosen: false     // on that monitor, so the others only wait
    property var atOnce: null       // what to take without asking: { x, y, width, height } across all monitors

    Component.onCompleted: Compositor.animate("hem-screenshot", "fade")

    function command(words) {
        const what = words[0] ?? "";
        const screen = Quickshell.screens.find(s => s.name === (words[1] ?? Monitors.active));
        if (what === "") {
            open ? close() : alone(start);
        } else if (what === "color" || what === "text") {
            open ? close() : alone(() => start(what));
        } else if (what === "all") {
            const right = Math.max(...Quickshell.screens.map(s => s.x + s.width));
            const bottom = Math.max(...Quickshell.screens.map(s => s.y + s.height));
            const x = Math.min(...Quickshell.screens.map(s => s.x));
            const y = Math.min(...Quickshell.screens.map(s => s.y));
            alone(() => atOnce = { x: x, y: y, width: right - x, height: bottom - y });
        } else if (what === "monitor") {
            if (!screen)
                return `there is no monitor "${words[1]}"; there are ${Quickshell.screens.map(s => s.name).join(", ")}`;
            alone(() => atOnce = { x: screen.x, y: screen.y, width: screen.width, height: screen.height });
        } else if (what === "window") {
            const window = windowsOn(screen)[0];
            if (!window)
                return "there is no window";
            alone(() => atOnce = { x: screen.x + window.x, y: screen.y + window.y, width: window.width, height: window.height });
        } else {
            return "use window, monitor, all, color, text, or nothing to choose";
        }
    }

    function start(what = "picture") {
        purpose = what;
        monitor = Monitors.active;
        chosen = false;
        Compositor.readWindows();
        open = true;
    }
    function close() {
        open = false;
    }

    // The windows that show on a monitor, in pixels, the one in use first.
    function windowsOn(screen) {
        const shown = (Compositor.desks[screen.name]?.tags ?? []).concat(Compositor.scratchpadsOn(screen.name)).filter(t => t.selected).map(t => t.number);
        return Compositor.windowsOn(screen.name).filter(w => shown.includes(w.tag))
            .sort((a, b) => Math.sign(a.tag) - Math.sign(b.tag) || b.floating - a.floating || a.recent - b.recent)
            .map(w => {
                const x = Math.max(0, Math.round(w.x * screen.width));
                const y = Math.max(0, Math.round(w.y * screen.height));
                return {
                    title: w.title,
                    recent: w.recent,
                    x: x,
                    y: y,
                    width: Math.min(screen.width, Math.round((w.x + w.width) * screen.width)) - x,
                    height: Math.min(screen.height, Math.round((w.y + w.height) * screen.height)) - y
                };
            })
            .filter(w => w.width > 0 && w.height > 0);
    }

    // without the preview of the last one in it
    function alone(go) {
        if (!_preview?.showing)
            return go();
        Notifications.putAway(_preview);
        wait.go = go;
        wait.restart();
    }
    // from a panel, which has to go first too
    function later() {
        wait.go = () => alone(start);
        wait.restart();
    }
    Timer {
        id: wait
        property var go
        interval: 400
        onTriggered: go()
    }

    // Takes the picture of an item that shows this part of the screen, pixel by pixel.
    // `sharp` is how many the monitor has for each of ours, and `ratio` how many the
    // window has. Qt multiplies the size it is given with that, and only knows whole
    // numbers, so the part can lose a pixel at its end.
    function grab(item, part, sharp, ratio, use) {
        const fit = length => Math.max(1, Math.floor(Math.round(length * sharp) / ratio + 0.001));
        const size = Qt.size(fit(part.width), fit(part.height));
        item.width = Math.round(size.width * ratio) / sharp;
        item.height = Math.round(size.height * ratio) / sharp;
        item.grabToImage(use, size);
    }

    function take(item, part, sharp, ratio, copy, save) {
        grab(item, part, sharp, ratio, picture => {
            _keep(picture, copy, save);
            open = false;
            atOnce = null;
        });
    }

    // ---- text

    property bool readsText: false      // tesseract is there
    Process {
        running: true
        command: ["sh", "-c", "command -v tesseract"]
        onExited: code => root.readsText = code === 0
    }

    // twice as big, as tesseract misreads letters the size of a screen's
    function takeText(item, part, sharp, ratio) {
        grab(item, part, 2 * sharp, ratio, picture => {
            open = false;
            const file = `${Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"}/hem-text.png`;
            if (!picture.saveToFile(file))
                return;
            Commands.popup({ icon: "match_case", value: -1, text: "Reading the text" });
            reader.command = ["sh", "-c", reader.script, "sh", file, options.text_languages.join("+")];
            reader.running = true;
        });
    }
    Process {
        id: reader
        // osd is not a language
        readonly property string script: `
            trap 'rm -f "$1"' EXIT
            command -v tesseract >/dev/null || exit 3
            languages=\${2:-$(tesseract --list-langs 2>/dev/null | sed '1d; /^osd$/d' | paste -sd+)}
            [ -n "$languages" ] || exit 4
            text=$(tesseract "$1" - -l "$languages" 2>/dev/null) || exit 4
            case $text in *[![:space:]]*) ;; *) exit 5 ;; esac
            printf %s "$text" | wl-copy >/dev/null 2>&1`
        onExited: code => {
            const problem = { 3: "It needs tesseract", 4: "tesseract needs a language, such as tesseract-data-eng", 5: "No text found" }[code];
            Commands.popup({ icon: problem ? "warning" : "content_copy", value: -1, text: problem ?? "Text copied" });
        }
    }

    // Keeps a picture, an ItemGrabResult.
    function _keep(picture, copy, save) {
        const folder = save ? options.folder.replace(/^~(?=\/|$)/, Quickshell.env("HOME")) : Quickshell.env("XDG_RUNTIME_DIR") || "/tmp";
        const name = save ? Qt.formatDateTime(new Date(), options.name).replace(/\//g, "-") : "hem-screenshot";
        writer.createObject(root, { picture: picture, folder: folder, file: `${folder}/${name}.png`, copy: copy, save: save });
    }

    Component {
        id: writer
        Process {
            id: writing
            property var picture
            property string folder
            property string file
            property bool copy
            property bool save

            running: true
            command: ["mkdir", "-p", folder]
            onExited: code => {
                const saved = code === 0 && picture.saveToFile(file);
                if (saved && copy)
                    Quickshell.execDetached(["sh", "-c", `wl-copy --type image/png < "$1"; [ -n "$2" ] || rm -f "$1"`, "sh", file, save ? "1" : ""]);
                root.tell(writing, saved);
                destroy();
            }
        }
    }

    property var _picture           // the preview needs it as long as it shows
    property var _preview: null

    function tell(shot, saved) {
        if (!saved) {
            Notifications.post({ symbol: "screenshot_region", app: "Screenshot", title: "It could not be saved", body: shot.file, urgent: true, seconds: 10 });
            return;
        }
        if (options.preview === 0)
            return;
        _picture = shot.picture;
        const file = shot.file;
        const show = { identifier: "default", text: "", invoke: () => Quickshell.execDetached(["xdg-open", file]) };
        _preview = Notifications.post({
            image: shot.save ? `file://${file}` : String(_picture.url),
            app: "Screenshot",
            title: !shot.save ? "Copied" : shot.copy ? "Saved and copied" : "Saved",
            body: shot.save ? file.split("/").pop() : "",
            seconds: options.preview,
            own: !shot.save ? [] : [
                show,
                { identifier: "open", text: "Open", invoke: show.invoke },
                { identifier: "delete", text: "Delete", invoke: () => Quickshell.execDetached(["rm", "-f", "--", file]) }
            ]
        });
    }

    Variants {
        model: root.open ? Quickshell.screens : []
        ShotScreen {
            required property var modelData
            screen: modelData
            shot: root
        }
    }

    LazyLoader {
        active: root.atOnce !== null
        ShotAtOnce { shot: root }
    }
}

// SPDX-License-Identifier: GPL-3.0-or-later
// The wallpapers, themes and accents that loom has, and which are in use. loom
// does all the work; without it there is only the problem.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

Singleton {
    id: root

    property var themes: []             // as `loom list themes --json` prints them
    property var accents: []
    property var wallpapers: []
    property string problem: ""

    // the values and the programs of loom; the panel has no use for them
    property bool detailed: false
    property var vars: []               // each { name, dark: { value, chosen }, light }
    property var apps: []               // each { name, enabled, installed }
    function value(mode, name) {
        const own = vars.find(v => v.name === name)?.[mode];
        return _wanted[`${mode} ${name}`] ?? own?.value ?? "";
    }
    function isChosen(mode, name) {
        return vars.find(v => v.name === name)?.[mode]?.chosen ?? false;
    }
    function follows(app) {
        return _wanted[`app ${app}`] ?? apps.find(a => a.name === app)?.enabled ?? false;
    }

    // what loom was told, and a function that takes it back
    signal chose(words: var, back: var)

    // what was chosen shows at once, before loom is done with it
    property var _wanted: ({})
    property var _waiting: []

    readonly property var _used: [].concat(...themes.filter(t => t.current).map(t => t.variants)).find(v => v.current)
    readonly property string mode: _wanted.mode ?? _used?.mode ?? "dark"
    readonly property string wallpaper: _wanted.wallpaper ?? wallpapers.find(w => w.current)?.path ?? ""
    readonly property string accent: _wanted.accent ?? accents.find(a => a.current)?.name ?? ""

    // one for each variant of the mode in use. A theme that is made from the
    // wallpaper has its colors only while it is in use.
    readonly property var variants: [].concat(...themes.map(theme => {
        const shown = theme.variants.filter(v => v.mode === mode);
        if (theme.generated)
            return [{ theme: theme.name, name: "", title: theme.title, generated: true, colors: shown[0]?.colors ?? null }];
        return shown.map(v => ({ theme: theme.name, name: v.name, title: theme.title, generated: false, colors: v.colors }));
    }))
    readonly property int variant: {
        const theme = _wanted.theme ?? themes.find(t => t.current)?.name;
        const name = _wanted.theme ? _wanted.variant : _used?.name;
        return variants.findIndex(v => v.theme === theme && (v.generated || v.name === name));
    }

    property bool _again: false
    function read() {
        _again = reader.running;
        if (!_again)
            reader.running = true;
    }

    function setMode(to) {
        const was = mode;
        if (to !== was)
            _choose("mode", ["mode", to], { mode: to, accent: undefined },      // every variant has its own accent
                () => setMode(was));
    }
    function setAccent(name) {
        const was = accent;
        if (name !== was)
            _choose("accent", ["accent", name], { accent: name }, () => setAccent(was));
    }
    function setWallpaper(path) {
        const was = wallpaper;
        if (path !== was)
            _choose("wallpaper", ["wallpaper", path], { wallpaper: path }, was ? () => setWallpaper(was) : null);
    }
    function setVariant(to) {
        const was = variants[variant];
        if (to.theme !== was?.theme || to.name !== was.name)
            _choose("theme", ["theme", to.theme, ...(to.generated ? [] : ["variant", to.name])],
                { theme: to.theme, variant: to.name, accent: undefined }, was ? () => setVariant(was) : null);
    }
    // without a value, what loom's config says counts again
    function setValue(mode, name, to) {
        const was = isChosen(mode, name) ? value(mode, name) : undefined;
        _choose(`${mode} ${name}`, ["set", `--${mode}`, name, ...(to === undefined ? [] : [to])], { [`${mode} ${name}`]: to },
            () => setValue(mode, name, was));
    }
    function setFollows(app, to) {
        _choose(`app ${app}`, ["app", app, to ? "on" : "off"], { [`app ${app}`]: to }, () => setFollows(app, !to));
    }

    // One after the other; of several of a kind, only the last one matters.
    function _choose(kind, words, wanted, back) {
        _wanted = Object.assign({}, _wanted, wanted);
        _waiting = _waiting.filter(w => w.kind !== kind).concat([{ kind, words }]);
        chose(words, back);
        _next();
    }
    function _next() {
        if (loom.running)
            return;
        const next = _waiting[0];
        if (!next) {
            read();
            return;
        }
        _waiting = _waiting.slice(1);
        loom.command = ["loom", ...next.words];
        loom.running = true;
    }

    Process {
        id: loom
        stderr: StdioCollector { id: complaints }
        onExited: code => {
            root.problem = code === 0 ? "" : complaints.text.trim().split("\n").pop().replace(/^\S*loom: /, "") || "loom failed";
            Qt.callLater(root._next);      // it counts as running until then
        }
    }

    Process {
        id: reader
        command: ["sh", "-c", "command -v loom >/dev/null || exit 9; "
            + "loom list themes --json && loom list accents --json && loom list wallpapers --json || exit; "
            + (root.detailed ? "loom list vars --json 2>/dev/null || echo '[]'; loom list apps --json 2>/dev/null || echo '[]'" : "echo '[]'; echo '[]'")]
        stdout: StdioCollector { id: lists }
        stderr: StdioCollector { id: errors }
        onExited: code => {
            if (loom.running || root._waiting.length > 0)
                return;             // it reads again after those
            if (root._again) {
                Qt.callLater(root.read);
                return;
            }
            if (code === 0) {
                [root.themes, root.accents, root.wallpapers, root.vars, root.apps] = lists.text.trim().split("\n").map(l => JSON.parse(l));
            } else {
                root.problem = code === 9 ? "loom isn't installed"
                    : /usage: /.test(errors.text) ? "loom is too old for this, update it"
                    : errors.text.trim().split("\n").pop().replace(/^\S*loom: /, "");
            }
            root._wanted = {};
        }
    }

    // the choice of a theme changes hem's own colors too, also from outside
    Connections {
        target: Config
        enabled: root.themes.length > 0
        function onThemeChanged() {
            if (!loom.running)
                root.read();
        }
    }
}

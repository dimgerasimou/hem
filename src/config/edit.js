// SPDX-License-Identifier: GPL-3.0-or-later
// Changes one option in the text of a settings file. All else in it stays as it
// is, with its comments.
.pragma library
.import "toml.js" as TomlLibrary

const part = /"(?:[^"\\]|\\.)*"|'[^']*'|[A-Za-z0-9_-]+/y;

// Returns the new text; without a value the option goes away. It throws if the
// result wouldn't be what was asked for.
function edited(text, path, value) {
    const wanted = changed(TomlLibrary.Toml.parse(text), path, value);
    const out = value === undefined ? without(text, path) : having(text, path, value);
    let right = false;
    try {
        right = JSON.stringify(sorted(TomlLibrary.Toml.parse(out))) === JSON.stringify(sorted(wanted));
    } catch (e) {}
    if (!right)
        throw new Error("this has to be changed in the file");
    return out;
}

// the same change to what the text says
function changed(data, path, value) {
    const out = Object.assign({}, data);
    const [key, ...rest] = path;
    if (rest.length > 0)
        out[key] = changed(isTable(out[key]) ? out[key] : {}, rest, value);
    else if (value === undefined)
        delete out[key];
    else
        out[key] = value;
    return out;
}

function isTable(value) {
    return value !== null && typeof value === "object" && !Array.isArray(value);
}

// tables in one order and without empty ones, to compare them
function sorted(value) {
    if (Array.isArray(value))
        return value.map(sorted);
    if (!isTable(value))
        return value;
    const out = {};
    for (const key of Object.keys(value).sort()) {
        const inside = sorted(value[key]);
        if (!isTable(inside) || Object.keys(inside).length > 0)
            out[key] = inside;
    }
    return out;
}

function having(text, path, value) {
    const lines = parts(text);
    const at = lines.find(l => !l.header && same(l.path, path));
    if (at)
        return text.slice(0, at.from) + toml(value, text.slice(at.from, at.to).includes("\n")) + text.slice(at.to);
    const around = lines.find(l => !l.header && isStart(l.path, path));
    if (around)
        return inside(text, around, path, value);

    const table = path.slice(0, -1);
    const line = `${keys(path.slice(-1))} = ${toml(value)}\n`;
    const mine = lines.filter(l => same(l.table, table));
    if (mine.length > 0)
        return insert(text, mine[mine.length - 1].end, line);
    // written as "bar.style = ..." next to others of the same table
    const near = lines.filter(l => !l.header && isStart(l.table, table) && isStart(table, l.path)).pop();
    if (near)
        return insert(text, near.end, `${keys(path.slice(near.table.length))} = ${toml(value)}\n`);
    if (table.length > 0)
        return `${ended(text)}${text.trim() === "" ? "" : "\n"}[${keys(table)}]\n${line}`;

    const first = lines.find(l => l.header);
    if (!first)
        return ended(text) + line;
    // before the comment of the first section
    const before = text.slice(0, first.start).match(/(?:[ \t]*#[^\n]*\n)*$/);
    return insert(text, before.index, `${line}\n`);
}

function without(text, path) {
    const lines = parts(text);
    // the option, or all of a table
    const gone = lines.filter(l => same(l.path, path) || isStart(path, l.path));
    if (gone.length === 0) {
        const around = lines.find(l => !l.header && isStart(l.path, path));
        if (!around)
            return text;
        const out = inside(text, around, path, undefined);
        return /^\{\}/.test(out.slice(around.from)) ? without(text, around.path) : out;
    }
    let out = text;
    for (const line of gone.reverse()) {
        const before = out.slice(0, line.start);
        const after = out.slice(line.end);
        // with an empty line on both sides, only one stays
        out = before + (/(^|\n\n)$/.test(before) ? after.replace(/^\n/, "") : after);
    }

    // a section with nothing left in it, and no comment in it or above it
    for (const line of parts(out).reverse()) {
        const rest = out.slice(line.end).match(/^\s*/)[0].length;
        const last = line.end + rest >= out.length || out[line.end + rest] === "[";
        if (line.header && isStart(line.path, path) && last && !/#[^\n]*\n$/.test(out.slice(0, line.start)))
            out = out.slice(0, line.start) + out.slice(line.end + rest);
    }
    return out.trim() === "" ? "" : out.replace(/^\n+/, "").replace(/\n\n+$/, "\n");
}

// in a table written as { }
function inside(text, line, path, value) {
    const now = TomlLibrary.Toml.parse(`it = ${text.slice(line.from, line.to)}`).it;
    if (!isTable(now))
        throw new Error("this has to be changed in the file");
    return text.slice(0, line.from) + toml(changed(now, path.slice(line.path.length), value)) + text.slice(line.to);
}

function insert(text, at, line) {
    const before = ended(text.slice(0, at));
    return before + line + text.slice(at);
}
function ended(text) {
    return text === "" || text.endsWith("\n") ? text : text + "\n";
}

// Every option and section header: { header, table, path, start, end, from, to }.
// It goes from start to end with its whole lines, its value from "from" to "to".
function parts(text) {
    const out = [];
    let table = [];
    let at = 0;
    while (at < text.length) {
        const start = at;
        while (/[ \t\r]/.test(text[at] ?? ""))
            at++;
        if (text[at] === "[") {
            const list = text[at + 1] === "[";
            const key = readKey(text, at + (list ? 2 : 1));
            table = list ? [...key.path, "[]"] : key.path;      // a list of tables is none of hem's
            at = lineEnd(text, key.to);
            out.push({ header: true, table, path: table, start, end: at });
        } else if (at < text.length && !/[#\n]/.test(text[at])) {
            const key = readKey(text, at);
            const from = key.to + text.slice(key.to).match(/^\s*=[ \t]*/)[0].length;
            const to = valueEnd(text, from);
            at = lineEnd(text, to);
            out.push({ header: false, table, path: [...table, ...key.path], start, end: at, from, to });
        } else {
            at = lineEnd(text, at);
        }
    }
    return out;
}

function readKey(text, at) {
    const path = [];
    for (;;) {
        at += text.slice(at).match(/^[ \t]*/)[0].length;
        part.lastIndex = at;
        const word = part.exec(text)[0];
        path.push(word[0] === '"' ? JSON.parse(word) : word[0] === "'" ? word.slice(1, -1) : word);
        at += word.length;
        const dot = text.slice(at).match(/^[ \t]*\./);
        if (!dot)
            return { path, to: at };
        at += dot[0].length;
    }
}

function valueEnd(text, at) {
    let deep = 0;
    let end = at;
    while (at < text.length) {
        const c = text[at];
        if (c === '"' || c === "'") {
            const mark = text.startsWith(c.repeat(3), at) ? c.repeat(3) : c;
            at += mark.length;
            while (at < text.length && !text.startsWith(mark, at))
                at += c === '"' && text[at] === "\\" ? 2 : 1;
            at += mark.length;
            while (mark.length === 3 && text[at] === c)
                at++;
            end = at;
            continue;
        }
        if (c === "#") {
            if (deep === 0)
                break;
            at = lineEnd(text, at);
            continue;
        }
        if (c === "\n" && deep === 0)
            break;
        if ("[{".includes(c))
            deep++;
        else if ("]}".includes(c))
            deep--;
        at++;
        if (!/\s/.test(c))
            end = at;
    }
    return end;
}

function lineEnd(text, at) {
    const end = text.indexOf("\n", at);
    return end < 0 ? text.length : end + 1;
}

function same(a, b) {
    return a.length === b.length && a.every((k, i) => k === b[i]);
}
// true if b is somewhere inside a
function isStart(a, b) {
    return a.length < b.length && a.every((k, i) => k === b[i]);
}

function keys(path) {
    return path.map(k => /^[A-Za-z0-9_-]+$/.test(k) ? k : JSON.stringify(k)).join(".");
}

function toml(value, tall = false) {
    if (Array.isArray(value)) {
        return tall && value.length > 0 ? `[\n${value.map(v => `    ${toml(v)},\n`).join("")}]`
            : `[${value.map(v => toml(v)).join(", ")}]`;
    }
    if (isTable(value)) {
        const things = Object.keys(value).map(k => `${keys([k])} = ${toml(value[k])}`);
        return things.length > 0 ? `{ ${things.join(", ")} }` : "{}";
    }
    return JSON.stringify(value);
}

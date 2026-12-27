// SPDX-License-Identifier: GPL-3.0-or-later
// Writes a settings file that hem changes itself: sections with one line for
// each thing in them, without what is empty or false.
.pragma library

function toml(name, data) {
    const out = [
        `#:schema /usr/share/hem/schema/${name}.json`,
        "",
        "# hem writes this file. You can edit it too, but hem doesn't keep your comments."
    ];
    for (const section in data) {
        const things = Object.entries(data[section]);
        if (things.length > 0)
            out.push("", `[${section}]`, ...things.map(([key, options]) => `${JSON.stringify(key)} = ${inline(options)}`));
    }
    return out.join("\n") + "\n";
}

function inline(options) {
    const set = Object.entries(options).filter(([, value]) => value);
    return set.length > 0 ? `{ ${set.map(([key, value]) => `${key} = ${JSON.stringify(value)}`).join(", ")} }` : "{}";
}

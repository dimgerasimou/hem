// SPDX-License-Identifier: GPL-3.0-or-later
// Where the items of the bar are drawn, and what moving one does to the lists.
// An item in a list is its name, and items that are joined are a list in it.
.pragma library

// Puts the items of each place next to each other, in as many lines as needed.
// size has width, chip, gap, inner (between joined ones), pad (around them),
// edge (of a place) and room (between places).
function layout(places, widthOf, size) {
    const chips = [], groups = [], zones = [];
    const tall = size.chip + 2 * size.pad;
    let top = 0;
    for (const { key, entries } of places) {
        let x = size.edge, line = 0, group = null;
        const lineY = () => top + size.edge + line * (tall + size.inner);
        const wrap = () => {
            x = size.edge;
            line++;
        };
        const most = size.width - size.edge;
        entries.forEach((entry, i) => {
            const joined = Array.isArray(entry);
            const names = joined ? entry : [entry];
            const pad = joined ? size.pad : 0;
            const whole = names.reduce((sum, n) => sum + widthOf(n), 0) + (names.length - 1) * size.inner + 2 * pad;
            if (x > size.edge && x + (size.edge + whole <= most ? whole : widthOf(names[0]) + 2 * pad) > most)
                wrap();
            const open = wentOn => {
                if (joined)
                    groups.push(group = { key: `${key} ${i} ${groups.length}`, x, y: lineY(), width: 0, height: tall, goesOn: false, wentOn });
                x += pad;
            };
            open(false);
            names.forEach((name, j) => {
                const width = widthOf(name);
                if (j > 0 && x + width + pad > most) {
                    if (joined)
                        group.goesOn = true;
                    wrap();
                    open(true);
                }
                chips.push({ name, zone: key, i, j: joined ? j : -1, last: j === names.length - 1, line, x, y: lineY() + size.pad, width });
                x += width;
                if (joined)
                    group.width = x + pad - group.x;
                x += size.inner;
            });
            x += pad - size.inner + size.gap;
        });
        const height = 2 * size.edge + (line + 1) * tall + line * size.inner;
        zones.push({ key, y: top, height, lines: line + 1 });
        top += height + size.room;
    }
    return { chips, groups, zones, height: Math.max(0, top - size.room) };
}

// What an item would do if it were dropped at x and y: { zone, i, j, how }, where
// how is before, after or join. Null is to leave it where it is.
function target(made, x, y, own, size) {
    const zone = made.zones.find(z => y < z.y + z.height + size.room / 2) ?? made.zones[made.zones.length - 1];
    const tall = size.chip + 2 * size.pad + size.inner;
    const line = Math.max(0, Math.min(zone.lines - 1, Math.floor((y - zone.y - size.edge) / tall)));
    const chips = made.chips.filter(c => c.zone === zone.key && c.line === line);
    const entry = (c, how) => ({ zone: zone.key, i: c.i, j: -1, how });
    const member = (c, how) => ({ zone: zone.key, i: c.i, j: c.j, how });
    const rim = 8;                      // at the ends of a group: next to it, not in it
    let before = null;
    for (const c of chips) {
        const joined = c.j >= 0;
        if (c.name === own) {
            if (x >= c.x - size.inner && x <= c.x + c.width + size.inner)
                return null;
        } else if (x < c.x + (c.j === 0 ? rim : 0)) {
            return c.j > 0 ? member(c, "before") : entry(c, "before");
        } else if (x <= c.x + c.width) {
            const part = (x - c.x) / c.width;
            if (!joined)
                return part < 0.25 ? entry(c, "before") : part > 0.75 ? entry(c, "after") : entry(c, "join");
            if (c.last && x > c.x + c.width - rim)
                return entry(c, "after");
            return member(c, part < 0.5 ? "before" : "after");
        }
        before = c;
    }
    if (!before)
        return { zone: zone.key, i: -1, j: -1, how: "after" };
    if (before.name === own && before.j < 0)
        return null;
    return before.last ? entry(before, "after") : member(before, "after");
}

// The places with the item moved to where target() says.
function moved(places, name, to) {
    const out = places.map(p => ({ key: p.key, entries: p.entries.map(e => Array.isArray(e) ? e.map(n => n === name ? null : n) : e === name ? null : e) }));
    const entries = out.find(p => p.key === to.zone)?.entries;
    if (entries) {
        if (to.i < 0)
            entries.push(name);
        else if (to.how === "join")
            entries[to.i] = [entries[to.i], name];
        else if (to.j >= 0)
            entries[to.i].splice(to.j + (to.how === "after" ? 1 : 0), 0, name);
        else
            entries.splice(to.i + (to.how === "after" ? 1 : 0), 0, name);
    }
    return tidy(out);
}

// Without empty places in the lists, and without groups of one.
function tidy(places) {
    return places.map(p => ({
        key: p.key,
        entries: p.entries.map(e => Array.isArray(e) ? e.filter(n => n !== null) : e)
            .filter(e => e !== null && e.length !== 0)
            .map(e => Array.isArray(e) && e.length === 1 ? e[0] : e)
    }));
}

// One step along the bar: past an item, or into a group or out of it.
function nudged(places, name, by) {
    return tidy(places.map(p => {
        const line = [].concat(...p.entries.map(e => Array.isArray(e) ? ["[", ...e, "]"] : [e]));
        const at = line.indexOf(name);
        if (at < 0 || line[at + by] === undefined)
            return p;
        line[at] = line[at + by];
        line[at + by] = name;
        const entries = [];
        let group = null;
        for (const word of line) {
            if (word === "[")
                entries.push(group = []);
            else if (word === "]")
                group = null;
            else
                (group ?? entries).push(word);
        }
        return { key: p.key, entries };
    }));
}

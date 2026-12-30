// SPDX-License-Identifier: GPL-3.0-or-later
// Finds what a few words mean, and reads what the tools print.
.pragma library

function words(typed) {
    return (typed.toLowerCase().match(/[\p{L}\d]+/gu) ?? []).filter(w => w.length > 2).map(w => w.replace(/s$/, ""));
}

// a name counts twice, and all the words together the most
function best(options, typed, most) {
    const wanted = words(typed);
    return options.map(o => {
        const name = o.name.toLowerCase();
        const about = o.about.toLowerCase();
        return { o, points: wanted.reduce((sum, w) => sum + 2 * name.includes(w) + about.includes(w), 0)
            + wanted.filter(w => name.includes(w) || about.includes(w)).length };
    }).filter(f => f.points > 0).sort((a, b) => b.points - a.points).slice(0, most).map(f => f.o);
}

function cut(text) {
    const clean = text.replace(/\x1b\[[\d;]*m/g, "").trim();
    return clean.length > 3000 ? clean.slice(0, 3000) + "\n(there is more)" : clean;
}

function lines(text, typed, most) {
    const wanted = words(typed);
    const found = text.split("\n").filter(l => l && wanted.some(w => l.toLowerCase().includes(w)));
    if (wanted.length === 0 || found.length === 0)
        return "Nothing found.";
    return cut(found.slice(0, most).join("\n") + (found.length > most ? `\n(and ${found.length - most} more)` : ""));
}

// the last ones, each only once
function log(text, typed) {
    const wanted = words(typed);
    const count = new Map();
    for (const line of text.split("\n").filter(l => l.trim())) {
        if (wanted.length > 0 && !wanted.some(w => line.toLowerCase().includes(w)))
            continue;
        const times = (count.get(line) ?? 0) + 1;
        count.delete(line);
        count.set(line, times);
    }
    const found = Array.from(count).slice(-15).map(([line, times]) => line.slice(0, 300) + (times > 1 ? ` (${times} times)` : ""));
    return found.length > 0 ? cut(found.join("\n")) : "Nothing found.";
}

// what SearXNG answers, with numbers from `first`
function web(text, first) {
    let results;
    try {
        results = JSON.parse(text).results.filter(r => /^https?:\/\//.test(r.url)).slice(0, 5);
    } catch (e) {
        return { text: "The search didn't work: SearXNG doesn't answer, or doesn't give JSON.", pages: [], links: [] };
    }
    return results.length === 0 ? { text: "Nothing found.", pages: [], links: [] } : {
        text: cut(results.map((r, i) => `Result ${first + i}: ${r.title}\n${r.url}\n${(r.content ?? "").slice(0, 400)}`).join("\n\n")),
        pages: results.map(r => ({ title: String(r.title), url: r.url })),
        links: results.slice(0, 3).map(r => r.url)
    };
}

// The parts of a page that are about the words, in their order. Rare words count more,
// those of the question less, and menus hardly. What is beside a good part, such as its
// title or an example, counts as well.
function page(text, typed, question) {
    const longest = 7000;
    const parts = text.replace(/^[ \t]*[━─]+$/gm, "").split(/\n\s*\n/).map(p => p.replace(/[ \t]+$/gm, "").replace(/^\n+/, "").slice(0, 2000)).filter(p => p.trim());
    const whole = parts.join("\n\n");
    if (whole.length <= longest)
        return whole;
    const lower = parts.map(p => p.toLowerCase());
    const menu = parts.map(p => {
        const all = p.split("\n");
        return all.length > 5 && all.filter(l => /^\s*[^\p{L}\d\s]\s/u.test(l) && l.length < 60).length > 0.7 * all.length;
    });
    const typedWords = words(typed);
    const wanted = Array.from(new Set([...typedWords, ...words(question)])).map(word => ({ word,
        worth: Math.log(1 + parts.length / (1 + lower.filter(p => p.includes(word)).length)) ** 2 * (typedWords.includes(word) ? 1 : 0.3) }));
    const own = lower.map(p => wanted.reduce((sum, w) => sum + (p.includes(w.word) ? w.worth : 0), 0));
    const points = own.map((p, i) => (p + Math.max(own[i - 1] ?? 0, own[i + 1] ?? 0) / 2) * (menu[i] ? 0.1 : 1));
    // without any of the words, the first real sentences
    const order = own.some(p => p > 0) ? points.map((p, i) => i).filter(i => points[i] > 0).sort((a, b) => points[b] - points[a] || a - b)
        : parts.map((p, i) => i).filter(i => parts[i].length > 100 && !menu[i]);
    const chosen = [];
    let length = 0;
    for (const i of order) {
        if (length + parts[i].length > longest)
            continue;
        chosen.push(i);
        length += parts[i].length + 2;
    }
    return "These are parts of the page:\n\n" + chosen.sort((a, b) => a - b).map((i, n) => (n > 0 && chosen[n - 1] !== i - 1 ? "[…]\n\n" : "") + parts[i]).join("\n\n");
}

// ---- options

// `hyprctl descriptions`
function hyprland(text) {
    const option = /"name": "(.*)",\s*"description": "(.*)",\s*"default": .*\s*"current": (.*)/;
    return text.split(/\}\s*,\s*\{/).map(t => option.exec(t)).filter(m => m)
        .map(([, name, about, now]) => ({ name, about, now: now.replace(/,$/, ""), hyprland: true }));
}

// `hem options`: the comments above an option, or its section, tell about it
function hem(text) {
    const found = [];
    let file = "", section = [], about = [], sectionAbout = "", fresh = false;
    for (const line of text.split("\n")) {
        const schema = /^#:schema .*?([^\/]+)(\/options)?\.json$/.exec(line);
        const header = /^#?\[([^\[\]]+)\]$/.exec(line);
        const option = /^#?([\w-]+) = /.exec(line);
        if (schema) {
            file = schema[1];
            section = [];
            sectionAbout = "";
        } else if (header) {
            section = header[1].split(".");
            sectionAbout = "";
            fresh = true;
        } else if (option) {
            found.push({ file, path: [...section, option[1]], name: `hem ${file}.toml: ${[...section, option[1]].join(".")}`,
                about: about.join(" ") || sectionAbout });
            fresh = false;
        } else if (/^# /.test(line)) {
            about.push(line.slice(2));
            continue;
        } else if (fresh && about.length > 0) {
            sectionAbout = about.join(" ");
            fresh = false;
        }
        about = [];
    }
    return found;
}

// Lua has points where Hyprland's names have colons
function unknown(text, names) {
    const known = new Set(names.map(n => n.replace(/[:.]/g, ":")));
    const sections = new Set(names.map(n => n.split(":")[0]));
    const found = text.match(/\b[a-z_]+(?:[:.][a-z_]+)+\b/g) ?? [];
    return found.filter((name, i) => found.indexOf(name) === i && sections.has(name.split(/[:.]/)[0])
        && !/\.(lua|toml|conf|sh|service|log|txt|json|nix)$/.test(name) && !Array.from(known).some(k => (k + ":").startsWith(name.replace(/[:.]/g, ":") + ":")));
}

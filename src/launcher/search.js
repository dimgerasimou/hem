// SPDX-License-Identifier: GPL-3.0-or-later
// How well something fits what was typed. The letters of a word may be apart,
// so "ffx" finds Firefox, but the closer they are the better.
.pragma library

function plain(text) {
    return text.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
}

function words(text) {
    return plain(text).split(/\s+/).filter(w => w !== "");
}

// Returns { score, marks }, with the places of the letters it found, or null.
function find(word, text) {
    const all = (from, length) => Array.from({ length }, (_, i) => from + i);
    let at = -1, start = -1;
    for (let i = text.indexOf(word); i >= 0; i = text.indexOf(word, i + 1)) {
        at = at < 0 ? i : at;
        if (i === 0 || /[^\p{L}\p{N}]/u.test(text[i - 1])) {
            start = i;
            break;
        }
    }
    const short = 10 * word.length / Math.max(text.length, 1);
    if (start >= 0)
        return { score: (start === 0 ? 100 : 85) + short, marks: all(start, word.length) };
    if (at >= 0)
        return { score: 60 + short, marks: all(at, word.length) };

    if (word.length < 2)
        return null;
    const marks = [];
    let from = 0, gaps = 0;
    for (const letter of word) {
        const i = text.indexOf(letter, from);
        if (i < 0)
            return null;
        gaps += marks.length > 0 && i > from ? 1 : 0;
        marks.push(i);
        from = i + 1;
    }
    const score = 50 + short - 8 * gaps - 2 * (from - marks[0] - word.length) - 5 * (marks[0] > 0);
    return score > 15 ? { score, marks } : null;
}

// Those that have every word, the best first. Each entry has a title and may
// have other words for it in "also". Bonuses are points by key. When strict, the letters have to be together.
function best(entries, typed, bonuses, most, strict = false) {
    const wanted = words(typed);
    const found = [];
    for (const entry of entries) {
        if (!entry._title) {
            entry._title = plain(entry.title);
            entry._also = plain(entry.also ?? "");
        }
        let score = 0, marks = [];
        for (const word of wanted) {
            const here = strict && !entry._title.includes(word) ? null : find(word, entry._title);
            const there = here ? null : entry._also.includes(word) ? find(word, entry._also) : null;
            if (!here && !there) {
                score = -1;
                break;
            }
            score += here ? here.score : there.score / 2 - 10;
            marks = here ? marks.concat(here.marks) : marks;
        }
        if (score >= 0)
            found.push({ entry, marks,
                score: score / Math.max(1, wanted.length) + (entry.weight ?? 0) + (bonuses[entry.key] ?? 0) });
    }
    found.sort((a, b) => b.score - a.score);
    return found.slice(0, most).map(f => Object.assign({}, f.entry, { marks: f.marks }));
}

// for a shell
function quote(text) {
    return `'${text.replace(/'/g, "'\\''")}'`;
}

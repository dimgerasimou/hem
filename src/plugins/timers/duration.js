// SPDX-License-Identifier: GPL-3.0-or-later
// How long a timer is, from text and back.
.pragma library

// "10m Tea", "1h30 Bread", "90 sec" or "14:30 Call" is { seconds, at, name },
// where "at" is only for a time of the day. "loose" also takes a number alone, for
// minutes. null is anything else.
function parse(text, loose, now) {
    const clock = text.match(/^\s*([01]?\d|2[0-3]):([0-5]\d)(?:\s+(.*))?$/);
    if (clock) {
        const start = new Date(now);
        const at = new Date(start.getFullYear(), start.getMonth(), start.getDate(), Number(clock[1]), Number(clock[2]));
        if (at <= start)
            at.setDate(at.getDate() + 1);
        return { seconds: Math.ceil((at - start) / 1000), at: `${clock[1]}:${clock[2]}`, name: (clock[3] || "").trim() };
    }
    const part = /^\s*(\d+(?:[.,]\d+)?)\s*(hours?|hrs?|h|minutes?|mins?|m|seconds?|secs?|s)(?![a-z])/i;
    let rest = text;
    let seconds = 0;
    let last = "";
    for (let found = rest.match(part); found; found = rest.match(part)) {
        last = found[2][0].toLowerCase();
        seconds += Number(found[1].replace(",", ".")) * { h: 3600, m: 60, s: 1 }[last];
        rest = rest.slice(found[0].length);
    }
    const alone = rest.match(/^\s*(\d+)(?=\s|$)/);
    if (alone && (last === "h" || last === "" && loose)) {
        seconds += Number(alone[1]) * 60;
        rest = rest.slice(alone[0].length);
    }
    seconds = Math.round(seconds);
    if (seconds < 1 || seconds > 100 * 3600 || rest !== "" && !/^\s/.test(rest))
        return null;
    return { seconds: seconds, at: "", name: rest.trim() };
}

// "1 hour 30 minutes"
function words(seconds) {
    const all = [[Math.floor(seconds / 3600), "hour"], [Math.floor(seconds / 60) % 60, "minute"], [seconds % 60, "second"]];
    return all.filter(p => p[0] > 0).map(p => `${p[0]} ${p[1]}${p[0] === 1 ? "" : "s"}`).join(" ");
}

// "1h 30m"
function brief(seconds) {
    const all = [[Math.floor(seconds / 3600), "h"], [Math.floor(seconds / 60) % 60, "m"], [seconds % 60, "s"]];
    return all.filter(p => p[0] > 0).map(p => p.join("")).join(" ");
}

// "24:59", or "1:24:59"
function clock(seconds) {
    const two = number => String(number).padStart(2, "0");
    const hours = Math.floor(seconds / 3600);
    return (hours > 0 ? `${hours}:${two(Math.floor(seconds / 60) % 60)}` : String(Math.floor(seconds / 60))) + ":" + two(seconds % 60);
}

// SPDX-License-Identifier: GPL-3.0-or-later
// Where the windows of a tag go in its small screen.
.pragma library

// how many in a row show small copies of a screen the biggest
function columns(count) {
    let best = 1;
    let size = 0;
    for (let n = 1; n <= count; n++) {
        const scale = 1 / Math.max(n, Math.ceil(count / n));
        if (scale >= size) {
            size = scale;
            best = n;
        }
    }
    return best;
}

// The tags row by row, then the scratchpads in rows of their own.
function cells(tags, scratchpads, columns) {
    const rows = Math.ceil(tags / columns);
    const cell = (i, count, from) => {
        const row = Math.floor(i / columns);
        return { row: from + row, column: i % columns, inRow: Math.min(columns, count - row * columns) };
    };
    return Array.from({ length: tags }, (_, i) => cell(i, tags, 0))
        .concat(Array.from({ length: scratchpads }, (_, i) => cell(i, scratchpads, rows)));
}

function _shared(a, b) {
    const width = Math.min(a.x + a.width, b.x + b.width) - Math.max(a.x, b.x);
    const height = Math.min(a.y + a.height, b.y + b.height) - Math.max(a.y, b.y);
    return Math.max(0, width) * Math.max(0, height);
}

// Windows are in parts of the monitor, from 0 to 1. They go where they really
// are. If you couldn't see one there, because another covers it or it is outside,
// they are side by side.
function places(windows, width, height, gap) {
    const monitor = { x: 0, y: 0, width: 1, height: 1 };
    const large = windows.filter(w => !w.floating);
    const hidden = windows.some(w => _shared(w, monitor) < w.width * w.height / 2)
        || large.some((a, i) => large.slice(i + 1).some(b =>
            _shared(a, b) > Math.min(a.width * a.height, b.width * b.height) / 2));
    return hidden ? _beside(windows, width, height, gap) : _real(windows, width, height);
}

function _real(windows, width, height) {
    const places = {};
    windows.forEach((w, i) => {
        const wide = Math.min(1, w.width);
        const high = Math.min(1, w.height);
        places[w.address] = {
            x: Math.max(0, Math.min(1 - wide, w.x)) * width,
            y: Math.max(0, Math.min(1 - high, w.y)) * height,
            width: wide * width,
            height: high * height,
            z: w.floating ? 100 + windows.length - w.recent : i
        };
    });
    return places;
}

function _beside(windows, width, height, gap) {
    const wide = columns(windows.length);
    const high = Math.ceil(windows.length / wide);
    const roomX = Math.max(1, (width - gap * (wide + 1)) / wide);
    const roomY = Math.max(1, (height - gap * (high + 1)) / high);
    const places = {};
    windows.forEach((w, i) => {
        const row = Math.floor(i / wide);
        const inRow = row === high - 1 ? windows.length - row * wide : wide;
        const scale = Math.min(roomX / (w.width * width), roomY / (w.height * height), 1);
        const place = { width: w.width * width * scale, height: w.height * height * scale, z: i };
        const left = (width - inRow * (roomX + gap) + gap) / 2 + i % wide * (roomX + gap);
        place.x = left + (roomX - place.width) / 2;
        place.y = gap + row * (roomY + gap) + (roomY - place.height) / 2;
        places[w.address] = place;
    });
    return places;
}

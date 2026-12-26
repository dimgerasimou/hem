// SPDX-License-Identifier: GPL-3.0-or-later
// Which letter or digit a key is, also while typing in Greek or another
// alphabet; then it goes by where the key is on a US keyboard.
pragma Singleton

import Quickshell

Singleton {
    readonly property var rows: ({ 10: "1234567890", 24: "qwertyuiop", 38: "asdfghjkl", 52: "zxcvbnm" })

    function of(event) {
        const typed = event.text.toLowerCase();
        if (/^[a-z0-9]$/.test(typed))
            return typed;
        if (!/[^\x00-\x7f]/.test(typed))
            return "";
        for (const first in rows) {
            const at = event.nativeScanCode - first;
            if (at >= 0 && at < rows[first].length)
                return rows[first][at];
        }
        return "";
    }
}

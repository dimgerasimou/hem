// SPDX-License-Identifier: GPL-3.0-or-later
// Who is logged in, and for how long the computer has been on.
pragma Singleton

import Quickshell
import Quickshell.Io

Singleton {
    // the first name if it is known, or the user name
    readonly property string name: {
        const user = Quickshell.env("USER") ?? "";
        const line = passwd.text().split("\n").find(l => l.startsWith(user + ":")) ?? "";
        return (line.split(":")[4] ?? "").split(/[ ,]/)[0] || user;
    }

    // such as "Up 6 hours 12 minutes"
    function uptime() {
        up.reload();
        const minutes = Math.floor(parseFloat(up.text()) / 60);
        const part = (n, word) => n > 0 ? ` ${n} ${word}${n === 1 ? "" : "s"}` : "";
        const days = Math.floor(minutes / 1440);
        return "Up" + (part(days, "day") + part(Math.floor(minutes / 60) % 24, "hour")
            + (days ? "" : part(minutes % 60, "minute")) || " less than a minute");
    }

    FileView {
        id: passwd
        path: "/etc/passwd"
        blockLoading: true
    }

    FileView {
        id: up
        path: "/proc/uptime"
        blockAllReads: true
    }
}

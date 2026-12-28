// SPDX-License-Identifier: GPL-3.0-or-later
// The packages that can be updated.

import qs.plugins

Plugin {
    items: ["updates"]
    panels: ({ updates: ["updates"] })
    commands: ({
        updates: words => {
            const what = words[0];
            if (what === "check")
                Updates.check();
            else if (what === "install")
                Updates.install();
            else if (what === "list")
                return { answer: Updates.packages.map(p => `${p.name} ${p.from} -> ${p.to}`).join("\n") };
            else
                return "use check, install or list";
        }
    })
}

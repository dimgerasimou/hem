// SPDX-License-Identifier: GPL-3.0-or-later
// Timers, from a command, the launcher or their panel.

import qs.plugins
import qs.services

Plugin {
    id: plugin

    // it starts right away, as one from before may have to ring
    readonly property var timers: Timers

    items: ["timer"]
    quick: ({
        timer: {
            icon: Timers.next?.ringing ? "notifications_active" : Timers.next?.paused ? "timer_pause" : "timer",
            title: "Timers",
            description: "The next one. A click pauses it, and the arrow opens them all.",
            text: Timers.next ? `${Timers.clock(Timers.next.remaining)} ${Timers.next.name}`.trim() : "None",
            on: Timers.next !== null && !Timers.next.paused,
            run: Timers.next ? () => plugin.command([Timers.next.ringing ? "stop" : "pause"]) : undefined,
            panel: "timers"
        }
    })
    panels: ({ timers: ["timer", "clock"] })
    commands: ({ timer: words => plugin.command(words) })
    completions: ({ timer: words => ["pause", "cancel"].includes(words.join(" "))
        ? Timers.entries.map(e => [Timers.title(e), Timers.clock(e.remaining)]) : [] })

    find: typed => {
        const timer = Timers.parse(typed.replace(/^\s*timer\s+/i, ""), /^\s*timer\s/i.test(typed));
        return !timer ? [] : [{ key: "", title: `Timer ${timer.at ? "until" : "for"} ${Timers.goal(timer)}`,
            note: timer.name, icon: "timer", run: () => plugin.start(timer) }];
    }

    function start(timer) {
        Timers.start(timer);
        Commands.popup({ icon: "timer", value: -1, text: [timer.name, Timers.goal(timer)].filter(t => t).join(" · ") });
    }

    function command(words) {
        const what = words[0];
        const name = words.slice(1).join(" ").toLowerCase();
        const entry = name ? Timers.entries.find(e => Timers.title(e).toLowerCase() === name) : Timers.next;
        if (what === "list")
            return { answer: Timers.entries.map(e => [Timers.clock(e.remaining), Timers.title(e),
                e.ringing ? "ringing" : e.paused ? "paused" : ""].join("\t").trim()).join("\n") };
        if (what === "stop" || what === "snooze") {
            Timers.ringing.forEach(e => what === "stop" ? Timers.remove(e) : Timers.snooze(e));
            return;
        }
        if (what === "pause" || what === "cancel") {
            if (!entry)
                return name ? "no timer has that name" : "there is no timer";
            what === "cancel" ? Timers.remove(entry) : Timers.pause(entry, !entry.paused);
            return;
        }
        const timer = Timers.parse(words.join(" "), true);
        if (!timer)
            return "use a time such as 10m, 1h30m or 14:30 and maybe a name, or list, pause, cancel, stop or snooze";
        start(timer);
    }
}

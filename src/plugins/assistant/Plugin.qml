// SPDX-License-Identifier: GPL-3.0-or-later
// Questions for a model that runs on this computer, which can look things up and,
// if you say yes, do something.

import qs.plugins
import qs.services

Plugin {
    id: plugin

    items: ["assistant"]
    quick: ({ assistant: { icon: "forum", title: "Assistant", description: "Opens it.", panel: "assistant" } })
    panels: ({ assistant: ["assistant"] })
    commands: ({ assistant: words => plugin.ask(words.join(" ")) })

    find: typed => {
        const question = /^\s*\?\s*(\S.*)$/.exec(typed)?.[1];
        return question ? [{ key: "", title: question, note: "Ask the assistant", icon: "forum", run: () => plugin.ask(question) }] : [];
    }

    function ask(question) {
        if (question !== "" && !Assistant.send(question))
            return "it is still answering";
        if (question === "" || Commands.openPanel !== "assistant")
            return Commands.commands.panel(["assistant"]);
    }
}

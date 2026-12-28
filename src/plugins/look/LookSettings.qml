// SPDX-License-Identifier: GPL-3.0-or-later
// The top of its page in the settings window: what the panel has, and what else
// loom can change.

import QtQuick
import qs.common
import qs.config

Column {
    id: root

    signal did(text: string, back: var)

    // The rows for the values stay while their values change, so they are made
    // from a text that only has the names and what they look like.
    readonly property string _kinds: JSON.stringify(Look.vars.map(v => [v.name, kind(v)]))
    readonly property string _apps: JSON.stringify(Look.apps.filter(a => a.installed).map(a => a.name))
    readonly property var sections: {
        const vars = JSON.parse(_kinds);
        const apps = JSON.parse(_apps);
        return [
            ...(vars.length === 0 ? [] : [Look.mode, Look.mode === "dark" ? "light" : "dark"].map((mode, i) => ({
                title: `Values for ${mode} mode`,
                about: i === 0 ? "What loom gives to every program." : "",
                options: vars.map(([name, schema]) => value(mode, name, schema))
            }))),
            ...(apps.length === 0 ? [] : [{
                title: "Programs",
                about: "",
                options: [{
                    path: ["Programs that follow"],
                    schema: { type: "array", items: { type: "string", enum: apps },
                        description: "One that doesn't keeps the colors it has now." },
                    get: () => apps.filter(app => Look.follows(app)),
                    set: names => {
                        const changed = apps.find(app => names.includes(app) !== Look.follows(app));
                        if (changed)
                            Look.setFollows(changed, names.includes(changed));
                    }
                }]
            }])
        ];
    }

    function kind(entry) {
        const values = [entry.dark?.value, entry.light?.value].filter(v => v !== undefined);
        if (values.every(v => /^(0|1|[01]?\.\d+)$/.test(v)) && (/opacity|dim/.test(entry.name) || values.some(v => v.includes("."))))
            return { type: "number", minimum: 0, maximum: 1 };
        if (values.every(v => /^\d+$/.test(v)))
            return { type: "integer", minimum: 0, maximum: 10000 };
        return values.every(v => v.startsWith("#")) ? { type: "string", format: "color" } : { type: "string" };
    }
    function value(mode, name, schema) {
        const isText = schema.type === "string";
        return {
            path: [name],
            schema,
            slow: true,         // every program follows, so not for each step of a slider
            usual: "what loom's config.ini says",
            get: () => isText ? Look.value(mode, name) : Number(Look.value(mode, name)),
            isSet: () => Look.isChosen(mode, name),
            set: to => Look.setValue(mode, name, to === undefined || to === "" ? undefined : String(to))
        };
    }

    spacing: Config.px(12)
    Component.onCompleted: {
        Look.detailed = true;
        choices.reset();
    }
    Component.onDestruction: Look.detailed = false

    Connections {
        target: Look
        function onChose(words, back) {
            root.did(`loom ${words.join(" ")}`, back);
        }
    }

    LookChoices {
        id: choices
        inPage: true
        across: root.width
    }
    Label {
        visible: Look.themes.length > 0 && Look.vars.length === 0
        width: parent.width
        text: "A newer loom also shows its values and programs here."
        wrapMode: Text.Wrap
        opacity: 0.65
        font.pixelSize: Config.px(13)
    }
}

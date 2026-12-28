// SPDX-License-Identifier: GPL-3.0-or-later
// Programs that need more rights ask for the password here, through polkit.
// Several wait for each other.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Polkit
import qs.config

Singleton {
    id: root

    // They stay as they were while the prompt goes away.
    property bool asking: false
    property string message
    property string program             // its icon, if it has one
    property var people: []             // who may allow it, { name, known }
    property int person: 0
    property string wants               // "Password", or what else it asks for
    property bool hidden: true          // what is typed
    property string said                // what came back
    property bool wrong: false          // and that it is an error
    property bool checking: false
    signal begun()
    signal emptied()                    // begin typing again
    signal refused()

    readonly property string problem: !Config.password.enabled || agent.item?.isRegistered || starting.running ? ""
        : "password.toml: polkit refused hem. If another program asks for passwords, stop it and restart hem"

    readonly property var _flow: agent.item?.flow ?? null
    property string _answer
    property bool _ready: false         // to send an answer
    property bool _answered: false
    property bool _news: false          // said something since the answer
    property int _failures: 0           // that nobody typed anything for

    function answer(text) {
        if (checking || !_flow)
            return;
        checking = true;
        _answer = text;
        _send();
    }

    // The question may not be there yet.
    function _send() {
        if (!checking || !_ready)
            return;
        const text = _answer;
        _answer = "";
        _ready = false;
        _answered = true;
        _news = false;
        _flow.submit(text);
    }

    function cancel() {
        if (_flow)
            _flow.cancelAuthenticationRequest();
    }

    function choose(index) {
        if (index === person || !_flow)
            return;
        person = index;
        _clear();
        _flow.selectedIdentity = _flow.identities[index];
        emptied();
    }

    function _clear() {
        _answer = "";
        _answered = false;
        _failures = 0;
        _news = false;
        checking = false;
        said = "";
        wrong = false;
    }

    function _begin() {
        _clear();
        const identities = Array.from(_flow.identities);
        const me = identities.findIndex(i => i.string === Quickshell.env("USER"));
        message = _flow.message;
        program = _flow.iconName;
        people = identities.map(i => ({ name: i.displayName.split(",")[0] || i.string, known: i.string === Quickshell.env("USER") }));
        person = Math.max(0, me);
        if (me > 0)
            _flow.selectedIdentity = _flow.identities[me];
        _ask();
        asking = true;
        begun();
    }

    function _ask() {
        _ready = _flow?.isResponseRequired ?? false;
        if (!_ready)
            return;
        wants = _flow.inputPrompt.replace(/:\s*$/, "") || "Password";
        hidden = !_flow.responseVisible;
        // it was not the last question
        if (_answered) {
            _answered = false;
            checking = false;
            emptied();
        }
        _send();
    }

    on_FlowChanged: {
        if (_flow) {
            _begin();
        } else {
            _answer = "";
            asking = false;
        }
    }

    Connections {
        target: root._flow
        function onIsResponseRequiredChanged() { root._ask(); }
        function onSupplementaryMessageChanged() {
            const text = root._flow.supplementaryMessage;
            root.said = root._news ? `${root.said.split("\n").pop()}\n${text}` : text;
            root._news = true;
            root.wrong = root._flow.supplementaryIsError;
        }
        function onAuthenticationFailed() {
            // it refuses without asking, and would go on forever
            root._failures = root._answered ? 0 : root._failures + 1;
            if (root._failures > 3) {
                Qt.callLater(root.cancel);
                return;
            }
            if (!root._answered)
                return;
            root._answered = false;
            root.checking = false;
            // the same message twice is not reported again
            if (!root._news && !(root.wrong && root._flow.supplementaryIsError))
                root.said = "That was wrong, try again";
            root.wrong = true;
            root.refused();
        }
    }

    LazyLoader {
        id: agent
        active: Config.password.enabled
        PolkitAgent { path: "/org/hem/PolkitAgent" }
    }
    Timer {
        id: starting
        running: Config.password.enabled
        interval: 3000
    }
}

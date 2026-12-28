// SPDX-License-Identifier: GPL-3.0-or-later
// What polkit asks for and what came of it, from hem-password. Only for
// password.qml; agent/hem-password.c describes the lines they send.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // They stay as they were while the prompt goes away.
    property bool asking: false
    property string message
    property string action              // what polkit calls it
    property string program             // its icon, if it has one
    property var people: []             // who may allow it, { name, known }
    property int person: 0
    property string wants               // "Password", or what else it asks for
    property bool hidden: true          // what is typed
    property string said                // what came back
    property bool wrong: false          // and that it is an error
    property bool checking: false
    signal emptied()                    // begin typing again
    signal refused()
    signal ended()

    property string _answer
    property bool _ready: false         // to send an answer
    property bool _answered: false
    property bool _news: false          // said something since the answer

    function answer(text) {
        if (checking || !asking)
            return;
        checking = true;
        _answer = text;
        _sendAnswer();
    }

    // The question may not be there yet.
    function _sendAnswer() {
        if (!checking || !_ready)
            return;
        const text = _answer;
        _answer = "";
        _ready = false;
        _answered = true;
        _news = false;
        _send(`answer ${text}`);
    }

    function cancel() {
        _send("cancel");
    }

    function choose(index) {
        if (index === person)
            return;
        person = index;
        _answer = "";
        _ready = false;
        _answered = false;
        _news = false;
        checking = false;
        said = "";
        wrong = false;
        _send(`person ${index}`);
        emptied();
    }

    function _send(line) {
        socket.write(line + "\n");
        socket.flush();
    }

    function _read(line) {
        const now = JSON.parse(line);
        if (now.people)
            _begin(now);
        else if (now.ask !== undefined)
            _ask(now.ask, now.visible);
        else if (now.say !== undefined)
            _say(now.say, now.error);
        else if (now.failed)
            _fail();
        else if (now.done)
            _end();
    }

    function _begin(request) {
        const user = Quickshell.env("USER");
        message = request.message;
        action = request.action;
        program = request.icon;
        people = request.people.map(p => ({ name: p.name.split(",")[0] || p.user, known: p.user === user }));
        choose(Math.max(0, people.findIndex(p => p.known)));
        asking = true;
    }

    function _ask(prompt, visible) {
        wants = prompt.replace(/:\s*$/, "") || "Password";
        hidden = !visible;
        _ready = true;
        // it was not the last question
        if (_answered) {
            _answered = false;
            checking = false;
            emptied();
        }
        _sendAnswer();
    }

    function _say(text, error) {
        said = _news ? `${said.split("\n").pop()}\n${text}` : text;
        _news = true;
        wrong = error;
    }

    function _fail() {
        _ready = false;
        if (!_answered)
            return;
        _answered = false;
        checking = false;
        if (!_news)
            said = "That was wrong, try again";
        wrong = true;
        refused();
    }

    function _end() {
        _answer = "";
        asking = false;
        ended();
    }

    Socket {
        id: socket
        path: Quickshell.env("HEM_PASSWORD")
        connected: true
        parser: SplitParser { onRead: line => root._read(line) }
        onConnectedChanged: {
            if (!connected)
                root._end();
        }
    }
}

// SPDX-License-Identifier: GPL-3.0-or-later
// Works things out with qalc, which also knows units and currencies.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string icon: "calculate"
    readonly property string hint: "Calculate, such as 20% of 80 or 5 km to mi"
    readonly property string layout: "list"

    property string _asked          // what the result is for
    property string _result
    property string _wanted
    property bool _copying: false   // as soon as the result is there
    property var _before: []        // the ones that were copied

    readonly property bool clearable: _before.length > 0
    function clear() {
        _before = [];
    }

    function looksLikeOne(typed) {
        return /^\s*=/.test(typed)
            || /^[\s(\-\d.,]*\d[\d.,)\s]*[-+*\/^%×÷]\s*[(\d.a-z]/i.test(typed)
            || /\d.*\s(to|in|of)\s+\S/i.test(typed)
            || /^\s*(sqrt|cbrt|sin|cos|tan|ln|log|log2|log10|exp|abs)\s*\(.*\d/i.test(typed);
    }

    // The last result stays until the next one is there.
    function answer(typed) {
        const sum = typed.replace(/^\s*=/, "").trim();
        if (sum !== _wanted)
            Qt.callLater(root._ask, sum);
        return sum === "" || _result === "" || _result === sum ? null
            : { key: "", title: _result, note: _asked, icon: "equal", run: () => root._copy() };
    }

    function find(typed) {
        const now = answer(typed);
        const before = _before.map(b => ({ key: "", title: b.result, note: b.sum, icon: "history",
            run: () => Launch.copy(b.result) }));
        return now ? [now, ...before] : before;
    }

    function _ask(sum) {
        if (sum === _wanted)
            return;
        _wanted = sum;
        _copying = false;
        if (sum === "")
            _result = "";
        else
            wait.restart();
    }

    function _copy() {
        if (_asked !== _wanted) {
            _copying = true;
            return;
        }
        _before = [{ sum: _asked, result: _result }, ..._before.filter(b => b.sum !== _asked)].slice(0, 20);
        Launch.copy(_result);
    }

    Timer {
        id: wait
        interval: 60
        onTriggered: {
            if (qalc.running)
                return;             // it asks again when it is done
            qalc.sum = root._wanted;
            qalc.command = ["timeout", "5", "qalc", "-t", "--", qalc.sum];
            qalc.running = true;
        }
    }
    Process {
        id: qalc
        property string sum
        stdout: StdioCollector { id: said }
        onExited: code => {
            if (sum !== root._wanted) {
                wait.restart();
                return;
            }
            root._asked = sum;
            root._result = code === 0 ? said.text.trim().split("\n").pop() : "";
            if (root._copying && root._result !== "")
                root._copy();
            root._copying = false;
        }
    }
}

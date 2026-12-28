// SPDX-License-Identifier: GPL-3.0-or-later
// Something longer than its place. A mouse wheel moves it smoothly, and a
// touchpad moves it along with the fingers.

import QtQuick
import qs.common
import qs.config

Flickable {
    id: root

    clip: true
    boundsBehavior: Flickable.StopAtBounds
    interactive: false

    function _within(y) {
        return Math.max(0, Math.min(Math.max(0, contentHeight - height), y));
    }
    function go(y, stiffness = 400) {
        if (!spring.running)
            spring.value = contentY;
        spring.stiffness = stiffness;
        spring.target = _within(y);
    }
    function jump(y) {
        spring.target = _within(y);
        spring.settle();
        contentY = spring.value;
    }
    // so that it can be seen
    function show(item) {
        const top = item.mapToItem(contentItem, 0, 0).y;
        const room = Config.px(60);
        if (top - room < contentY)
            go(top - room);
        else if (top + item.height + room > contentY + height)
            go(top + item.height + room - height);
    }
    onContentHeightChanged: if (contentY > _within(contentY)) jump(contentY)

    Spring {
        id: spring
        still: Config.bar.animation === "none"
        onValueChanged: if (running || still) root.contentY = value
    }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            const from = spring.running ? spring.target : root.contentY;
            if (event.pixelDelta.y !== 0)
                root.go(from - 1.5 * event.pixelDelta.y, 2000);
            else if (event.angleDelta.y !== 0)
                root.go(from - event.angleDelta.y / 120 * Config.px(110), 400);
        }
    }

    // where it is
    Rectangle {
        parent: root
        visible: root.contentHeight > root.height + 1
        x: root.width - width - Config.px(4)
        y: Config.px(4) + (root.height - height - Config.px(8)) * root.contentY / Math.max(1, root.contentHeight - root.height)
        width: Config.px(4)
        height: Math.max(Config.px(30), root.height * root.height / Math.max(1, root.contentHeight))
        radius: width / 2
        color: Qt.alpha(Config.theme.text, 0.3)
    }
}

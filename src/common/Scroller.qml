// SPDX-License-Identifier: GPL-3.0-or-later
// Something longer than its place. A mouse wheel moves it smoothly, and a touchpad moves
// it along with the fingers and rolls on. The bar at the side can be dragged.

import QtQuick
import qs.config

Flickable {
    id: root

    clip: true
    boundsBehavior: Flickable.StopAtBounds
    interactive: false

    signal scrolled()                   // by the user
    readonly property real goal: spring.running ? spring.target : contentY
    readonly property real farthest: Math.max(0, contentHeight - height)

    // these don't use farthest, which can be a moment late
    function toEnd() {
        jump(contentHeight - height);
    }
    function _within(y) {
        return Math.max(0, Math.min(contentHeight - height, y));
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
    // Qt gives pixels for a mouse wheel too, but only fingers have a phase
    WheelHandler {
        id: wheel
        property real speed: 0          // of the fingers, in pixels per second
        property double last: 0
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            const fingers = event.phase !== Qt.NoScrollPhase;
            if (fingers && event.pixelDelta.y !== 0) {
                const by = -2 * event.pixelDelta.y;
                const now = Date.now();
                const time = Math.max(4, now - last) / 1000;
                speed = time > 0.1 ? 0 : speed + 0.4 * (by / time - speed);
                last = now;
                root.go(root.goal + by, 2000);
                left.restart();
            } else if (!fingers && event.angleDelta.y !== 0) {
                left.stop();
                root.go(root.goal - event.angleDelta.y / 120 * Config.px(110), 400);
            }
            root.scrolled();
        }
    }
    // it rolls on when the fingers leave
    Timer {
        id: left
        interval: 50
        onTriggered: {
            if (Math.abs(wheel.speed) > 200)
                root.go(root.goal + wheel.speed * 0.3, 100);
            wheel.speed = 0;
            root.scrolled();
        }
    }

    // where it is
    Rectangle {
        id: bar
        parent: root
        visible: root.contentHeight > root.height + 1
        x: root.width - width - Config.px(4)
        y: Config.px(4) + (root.height - height - Config.px(8)) * root.contentY / Math.max(1, root.farthest)
        width: Config.px(4)
        height: Math.max(Config.px(30), root.height * root.height / Math.max(1, root.contentHeight))
        radius: width / 2
        color: Qt.alpha(Config.theme.text, grip.containsMouse || grip.pressed ? 0.6 : 0.3)
    }
    MouseArea {
        id: grip
        parent: root
        visible: bar.visible
        x: root.width - width
        width: Config.px(12)
        height: root.height
        hoverEnabled: true
        preventStealing: true
        property real held                  // where on the bar
        onPressed: mouse => {
            held = mouse.y >= bar.y && mouse.y <= bar.y + bar.height ? mouse.y - bar.y : bar.height / 2;
            pull(mouse.y);
        }
        onPositionChanged: mouse => {
            if (pressed)
                pull(mouse.y);
        }
        function pull(y) {
            root.jump((y - held - Config.px(4)) / Math.max(1, root.height - bar.height - Config.px(8)) * root.farthest);
            root.scrolled();
        }
    }
}

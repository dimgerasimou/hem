// SPDX-License-Identifier: GPL-3.0-or-later
// A window in the overview: its picture, or its icon while there is none.

import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.common
import qs.config
import qs.plugins
import qs.services

Item {
    id: item

    required property string address
    required property var place
    readonly property var entry: place.windows.find(w => w.address === address) ?? null
    readonly property var spot: place.places[address] ?? { x: x, y: y, width: width, height: height, z: 0 }
    readonly property bool chosen: place.window === address
    readonly property var drag: place.overview.drag
    readonly property bool dragged: drag?.address === address && drag.from === place.monitor
    property point held             // where it was last while dragged

    x: dragged ? drag.x - place.screen.x : placeX.value
    y: dragged ? drag.y - place.screen.y : placeY.value
    width: placeWidth.value
    height: placeHeight.value
    z: dragged ? 1000 : spot.z

    component PlaceSpring: Spring {
        stiffness: 500
        still: item.place.still || !item.place.ready
    }
    PlaceSpring { id: placeX; target: item.spot.x }
    PlaceSpring { id: placeY; target: item.spot.y }
    PlaceSpring { id: placeWidth; target: item.spot.width }
    PlaceSpring { id: placeHeight; target: item.spot.height }

    function startFrom(spring, value) {
        if (spring.still)
            return;
        spring.value = value;
        spring.running = true;
    }
    onDraggedChanged: if (!dragged) {
        startFrom(placeX, held.x);
        startFrom(placeY, held.y);
    }
    Component.onCompleted: {
        [placeX, placeY, placeWidth, placeHeight].forEach(s => s.settle());
        // it comes from another monitor
        if (drag?.address === address && drag.from !== place.monitor) {
            startFrom(placeX, drag.x - place.screen.x);
            startFrom(placeY, drag.y - place.screen.y);
            startFrom(placeWidth, drag.width);
            startFrom(placeHeight, drag.height);
            place.overview.drag = null;
        }
    }

    WindowPicture {
        id: picture
        anchors.fill: parent
        entry: item.entry
        chosen: item.chosen || item.dragged
    }

    Rectangle {
        anchors.fill: parent
        radius: Config.px(10)
        color: "transparent"
        border.color: item.entry?.urgent ? Config.theme.error : item.chosen ? Config.theme.accent : Qt.alpha(Config.theme.text, 0.15)
        border.width: Config.px(item.chosen || item.entry?.urgent ? 2 : 1)
    }

    IconImage {
        visible: Plugins.options.overview.icons && picture.shown && !item.chosen
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Config.px(8)
        implicitSize: Config.px(28)
        source: picture.icon
    }

    Rectangle {
        visible: item.chosen && !item.dragged && title.text !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Config.px(8)
        width: name.width + Config.px(20)
        height: Config.px(30)
        radius: height / 2
        color: Qt.alpha(Config.theme.background, 0.9)
        Row {
            id: name
            anchors.centerIn: parent
            spacing: Config.px(6)
            IconImage {
                id: small
                anchors.verticalCenter: parent.verticalCenter
                visible: picture.icon !== ""
                implicitSize: Config.px(18)
                source: picture.icon
            }
            Label {
                id: title
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, Math.max(Config.px(60), item.width - Config.px(60)))
                text: item.entry?.title ?? ""
                elide: Text.ElideRight
                font.pixelSize: Config.px(13)
            }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        hoverEnabled: true
        property point pressedAt
        property bool moved         // since the button is down

        onPressed: event => {
            pressedAt = Qt.point(event.x, event.y);
            moved = false;
        }
        onPositionChanged: event => {
            if (pressedButtons & Qt.LeftButton) {
                const far = Math.hypot(event.x - pressedAt.x, event.y - pressedAt.y) > Config.px(8);
                if (!moved && !far)
                    return;
                moved = true;
                const at = mapToItem(item.parent, event.x, event.y);
                item.held = Qt.point(at.x - pressedAt.x, at.y - pressedAt.y);
                item.place.overview.drag = {
                    address: item.address,
                    entry: item.entry,
                    from: item.place.monitor,
                    x: item.held.x + item.place.screen.x,
                    y: item.held.y + item.place.screen.y,
                    width: item.width,
                    height: item.height,
                    mouseX: at.x + item.place.screen.x,
                    mouseY: at.y + item.place.screen.y
                };
            } else {
                item.place.choose(item.entry.tag, item.address);
            }
        }
        onReleased: if (item.dragged) item.place.overview.drop()
        onCanceled: if (item.dragged) item.place.overview.drag = null
        onClicked: event => {
            if (event.button === Qt.MiddleButton)
                Compositor.closeWindow(item.address);
            else if (!moved)
                item.place.overview.go(item.place.monitor, item.entry.tag, item.address);
        }
    }
}

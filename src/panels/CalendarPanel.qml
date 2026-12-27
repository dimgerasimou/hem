// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Quickshell
import qs.common
import qs.config

PanelContent {
    id: panel

    readonly property var options: Config.panels.calendar
    readonly property int cell: Config.px(38)
    readonly property int columns: options.week_numbers ? 8 : 7
    readonly property int firstDay: ({ auto: Qt.locale().firstDayOfWeek % 7, monday: 1, sunday: 0 })[options.first_day]

    property int away: 0                // months from this one
    readonly property date today: clock.date
    readonly property date month: new Date(today.getFullYear(), today.getMonth() + away, 1)
    readonly property int before: (month.getDay() - firstDay + 7) % 7

    function reset() {
        away = 0;
    }

    function day(index) {
        return new Date(month.getFullYear(), month.getMonth(), 1 - before + index);
    }

    // the week that has most of these seven days, as ISO 8601 counts them
    function week(row) {
        const day = panel.day(row * 7);
        day.setDate(day.getDate() + (4 - day.getDay() + 7) % 7);
        const first = new Date(day.getFullYear(), 0, 1);
        return 1 + Math.floor(Math.round((day - first) / 86400000) / 7);
    }

    function turn(by) {
        away += by;
        arrive.from = by > 0 ? cell : -cell;
        if (Config.bar.animation !== "none")
            arrival.restart();
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Item {
        width: days.width
        height: Config.px(38)

        PanelButton {
            text: panel.month.toLocaleDateString(Qt.locale(), "MMMM yyyy")
            onClicked: if (panel.away !== 0) panel.turn(-panel.away)
        }
        Row {
            anchors.right: parent.right
            PanelButton {
                icon: "chevron_left"
                onClicked: panel.turn(-1)
            }
            PanelButton {
                icon: "chevron_right"
                onClicked: panel.turn(1)
            }
        }
    }

    Item {
        width: days.width
        height: days.height
        clip: true

        Grid {
            id: days
            columns: panel.columns

            ParallelAnimation {
                id: arrival
                NumberAnimation { id: arrive; target: days; property: "x"; to: 0; duration: 260; easing.type: Easing.OutCubic }
                NumberAnimation { target: days; property: "opacity"; from: 0; to: 1; duration: 260 }
            }

            Repeater {
                model: 7 * panel.columns
                Item {
                    id: place
                    required property int index
                    readonly property int row: Math.floor(index / panel.columns) - 1
                    readonly property int column: index % panel.columns - (panel.columns - 7)
                    readonly property date day: panel.day(row * 7 + column)
                    readonly property bool isDay: row >= 0 && column >= 0
                    readonly property bool isToday: isDay && day.toDateString() === panel.today.toDateString()

                    width: panel.cell
                    height: row < 0 ? Config.px(26) : panel.cell

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: Config.px(2)
                        visible: place.isToday
                        radius: height / 2
                        color: Config.theme.accent
                    }
                    Label {
                        anchors.centerIn: parent
                        text: place.isDay ? place.day.getDate()
                            : place.column >= 0 ? Qt.locale().dayName((panel.firstDay + place.column) % 7, Locale.ShortFormat)
                            : place.row >= 0 ? panel.week(place.row) : ""
                        color: place.isToday ? Config.theme.background : Config.theme.text
                        opacity: place.isToday ? 1 : !place.isDay ? 0.45
                            : place.day.getMonth() === panel.month.getMonth() ? 1 : 0.3
                        font.pixelSize: Config.px(place.isDay ? 14 : 12)
                        font.features: ({ "tnum": 1 })
                    }
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            WheelSteps { id: steps }
            onWheel: event => {
                const by = steps.of(event);
                if (by !== 0)
                    panel.turn(-by);
            }
        }
    }
}

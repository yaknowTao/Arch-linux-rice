import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

// Floating Calendar Popup with click-outside-to-close backdrop + Escape key
PanelWindow {
    id: calWin
    required property var sysState

    visible: sysState.calendarOpen
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"

    property int viewYear: (new Date()).getFullYear()
    property int viewMonth: (new Date()).getMonth()

    onVisibleChanged: {
        if (visible) calBackdrop.forceActiveFocus();
    }

    readonly property var monthNames: [
        "JANUARY", "FEBRUARY", "MARCH", "APRIL", "MAY", "JUNE",
        "JULY", "AUGUST", "SEPTEMBER", "OCTOBER", "NOVEMBER", "DECEMBER"
    ]

    function buildDays(year, month) {
        let firstDay = new Date(year, month, 1).getDay();
        let daysInMonth = new Date(year, month + 1, 0).getDate();
        let daysInPrev = new Date(year, month, 0).getDate();
        let now = new Date();
        let cells = [];

        for (let i = firstDay - 1; i >= 0; i--) {
            cells.push({ day: daysInPrev - i, current: false, today: false });
        }
        for (let d = 1; d <= daysInMonth; d++) {
            let isToday = (year === now.getFullYear() && month === now.getMonth() && d === now.getDate());
            cells.push({ day: d, current: true, today: isToday });
        }
        while (cells.length < 42) {
            cells.push({ day: cells.length - (firstDay + daysInMonth) + 1, current: false, today: false });
        }
        return cells;
    }

    Item {
        id: calBackdrop
        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: sysState.closeAll()

        // Click anywhere outside the calendar card -> closes it!
        MouseArea {
            anchors.fill: parent
            onClicked: sysState.closeAll()
        }

        Rectangle {
            anchors.top: parent.top
            anchors.topMargin: 42
            anchors.horizontalCenter: parent.horizontalCenter
            width: 300
            height: 335
            radius: 14
            color: Theme.cardBg
            border.width: 1.5
            border.color: Theme.border

            // Swallow clicks inside card
            MouseArea { anchors.fill: parent }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 10

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: sysState.timeStr
                    color: Theme.cyan
                    font.family: Theme.fontDot
                    font.pixelSize: 32
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: sysState.dateStr
                    color: Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: 11
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Theme.borderDim
                }

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "‹"
                        color: Theme.nothingRed
                        font.family: Theme.fontIcon
                        font.pixelSize: 18
                        MouseArea {
                            anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (calWin.viewMonth === 0) { calWin.viewMonth = 11; calWin.viewYear -= 1; }
                                else calWin.viewMonth -= 1;
                            }
                        }
                    }
                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: calWin.monthNames[calWin.viewMonth] + "  " + calWin.viewYear
                        color: Theme.fg
                        font.family: Theme.font
                        font.pixelSize: 12
                    }
                    Text {
                        text: "›"
                        color: Theme.nothingRed
                        font.family: Theme.fontIcon
                        font.pixelSize: 18
                        MouseArea {
                            anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (calWin.viewMonth === 11) { calWin.viewMonth = 0; calWin.viewYear += 1; }
                                else calWin.viewMonth += 1;
                            }
                        }
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 7
                    columnSpacing: 2
                    Repeater {
                        model: ["SU", "MO", "TU", "WE", "TH", "FR", "SA"]
                        delegate: Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: modelData
                            color: Theme.yellow
                            font.family: Theme.font
                            font.pixelSize: 10
                        }
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    columns: 7
                    rowSpacing: 2
                    columnSpacing: 2
                    Repeater {
                        model: calWin.buildDays(calWin.viewYear, calWin.viewMonth)
                        delegate: Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 24
                            radius: 6
                            color: modelData.today ? Theme.nothingRed : "transparent"
                            Text {
                                anchors.centerIn: parent
                                text: modelData.day
                                color: modelData.today ? Theme.bgSolid : (modelData.current ? Theme.fg : Theme.fgMuted)
                                font.family: Theme.font
                                font.pixelSize: 11
                            }
                        }
                    }
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

// Full-Height Left-Hand Sidebar with DASH, NOTIFS, WI-FI (inline password), BT, and Audio Visualizer
PanelWindow {
    id: sideWin
    required property var sysState

    visible: sysState.sidebarOpen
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

    property string expandedWifiSsid: ""
    property bool showWifiPass: false

    onVisibleChanged: {
        if (visible) {
            backdropKey.forceActiveFocus();
        } else {
            expandedWifiSsid = "";
            showWifiPass = false;
        }
    }

    // Reusable Circular Gauge
    component RingGauge: Item {
        property int value: 0
        property string label: ""
        property color ringColor: Theme.accent
        implicitWidth: 74
        implicitHeight: 82

        Canvas {
            width: 58
            height: 58
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            property int val: parent.value
            property color col: parent.ringColor
            onValChanged: requestPaint()
            onColChanged: requestPaint()

            onPaint: {
                let ctx = getContext("2d");
                ctx.reset();
                let cx = width / 2, cy = height / 2, r = 23;
                let start = -Math.PI / 2;
                ctx.beginPath();
                ctx.arc(cx, cy, r, 0, Math.PI * 2);
                ctx.lineWidth = 5;
                ctx.strokeStyle = "#22273a";
                ctx.stroke();

                let end = start + (Math.PI * 2 * Math.max(0, Math.min(100, val)) / 100);
                ctx.beginPath();
                ctx.arc(cx, cy, r, start, end);
                ctx.lineWidth = 5;
                ctx.lineCap = "round";
                ctx.strokeStyle = col;
                ctx.stroke();
            }

            Text {
                anchors.centerIn: parent
                text: parent.val + "%"
                color: Theme.fg
                font.family: Theme.font
                font.pixelSize: 11
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            text: parent.label
            color: parent.ringColor
            font.family: Theme.font
            font.pixelSize: 10
        }
    }

    // Full-screen click-outside-to-close backdrop
    Item {
        id: backdropKey
        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: sysState.closeAll()

        MouseArea {
            anchors.fill: parent
            onClicked: sysState.closeAll()
        }

        // Full-Height Right-Hand Sidebar Container
        Rectangle {
            id: panel
            anchors {
                top: parent.top
                bottom: parent.bottom
                right: parent.right
                topMargin: 40
                bottomMargin: 8
                rightMargin: 8
            }
            width: 372
            radius: 16
            color: Theme.bg
            border.width: 1.5
            border.color: Theme.border

            // Swallow clicks inside the sidebar so backdrop doesn't close it
            MouseArea {
                anchors.fill: parent
                onClicked: {}
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 10

                // ── TOP TAB BAR (DASH | NOTIFS | WI-FI | BT) ──
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: [
                            { id: "dash",   icon: "󰕮", label: "DASH" },
                            { id: "notifs", icon: "󰂚", label: "NOTIF" },
                            { id: "wifi",   icon: "󰤨", label: "WI-FI" },
                            { id: "bt",     icon: "󰂯", label: "BT" }
                        ]
                        delegate: Rectangle {
                            property bool active: sysState.sidebarTab === modelData.id
                            Layout.fillWidth: true
                            height: 30
                            radius: 10
                            color: active ? Theme.nothingRed : (tabMouse.containsMouse ? Theme.surfaceHover : Theme.surface)
                            border.width: 1
                            border.color: active ? Theme.nothingRed : Theme.borderDim

                            Row {
                                anchors.centerIn: parent
                                spacing: 4
                                Text {
                                    text: modelData.icon
                                    color: active ? Theme.bgSolid : Theme.cyan
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                                Text {
                                    text: modelData.label
                                    color: active ? Theme.bgSolid : Theme.fg
                                    font.family: Theme.font
                                    font.pixelSize: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                                Rectangle {
                                    visible: modelData.id === "notifs" && sysState.unreadCount > 0 && !active
                                    width: 14
                                    height: 14
                                    radius: 7
                                    color: Theme.nothingRed
                                    anchors.verticalCenter: parent.verticalCenter
                                    Text {
                                        anchors.centerIn: parent
                                        text: sysState.unreadCount > 9 ? "9+" : sysState.unreadCount
                                        color: Theme.bgSolid
                                        font.family: Theme.font
                                        font.pixelSize: 8
                                    }
                                }
                            }

                            MouseArea {
                                id: tabMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: sysState.openSidebar(modelData.id)
                            }
                        }
                    }
                }

                // ═══════════════════════════════════════════════
                // TAB 1: DASHBOARD (Full-height scrollable)
                // ═══════════════════════════════════════════════
                Flickable {
                    visible: sysState.sidebarTab === "dash"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentHeight: dashCol.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    ColumnLayout {
                        id: dashCol
                        width: parent.width
                        spacing: 10

                        // 1. Profile + Power Card
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 78
                            radius: 12
                            color: Theme.cardBg
                            border.width: 1
                            border.color: Theme.borderDim

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 12

                                Rectangle {
                                    width: 52
                                    height: 52
                                    radius: 26
                                    color: Theme.surface
                                    border.width: 2
                                    border.color: Theme.cyan

                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰣇"
                                        color: Theme.cyan
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 24
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 3

                                    Text {
                                        text: sysState.userName.toUpperCase()
                                        color: Theme.cyan
                                        font.family: Theme.fontDot
                                        font.pixelSize: 17
                                    }

                                    Text {
                                        text: sysState.uptimeStr
                                        color: Theme.fgDim
                                        font.family: Theme.font
                                        font.pixelSize: 10
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }

                                    Row {
                                        spacing: 8
                                        Layout.topMargin: 2
                                        Repeater {
                                            model: [
                                                { icon: "󰌾", col: Theme.cyan,   cmd: ["hyprlock"] },
                                                { icon: "󰤄", col: Theme.purple, cmd: ["systemctl", "suspend"] },
                                                { icon: "󰜉", col: Theme.yellow, cmd: ["systemctl", "reboot"] },
                                                { icon: "󰐥", col: Theme.red,    cmd: ["systemctl", "poweroff"] }
                                            ]
                                            delegate: Rectangle {
                                                width: 28
                                                height: 20
                                                radius: 6
                                                color: pMouse.containsMouse ? Theme.surfaceHover : Theme.surface
                                                Text {
                                                    anchors.centerIn: parent
                                                    text: modelData.icon
                                                    color: modelData.col
                                                    font.family: Theme.fontIcon
                                                    font.pixelSize: 12
                                                }
                                                MouseArea {
                                                    id: pMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        sysState.closeAll();
                                                        sysState.runCmd(modelData.cmd);
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // 1.5. QUICK CONTROLS GRID (ECO, EYE CARE, AIRPLANE, DND, LOCATION, SHOT)
                        GridLayout {
                            Layout.fillWidth: true
                            columns: 3
                            rowSpacing: 6
                            columnSpacing: 6

                            // ECO MODE (Battery Saver)
                            Rectangle {
                                Layout.fillWidth: true
                                height: 50
                                radius: 12
                                color: sysState.ecoMode ? "#289ece6a" : (ecoM.containsMouse ? Theme.surfaceHover : Theme.cardBg)
                                border.width: 1
                                border.color: sysState.ecoMode ? Theme.green : Theme.borderDim

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 3
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: "󰌪"
                                        color: sysState.ecoMode ? Theme.green : Theme.fgDim
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 16
                                    }
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: sysState.ecoMode ? "ECO ON" : "ECO"
                                        color: sysState.ecoMode ? Theme.green : Theme.fg
                                        font.family: Theme.font
                                        font.pixelSize: 9
                                    }
                                }

                                MouseArea {
                                    id: ecoM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: sysState.toggleEco()
                                }
                            }

                            // EYE CARE (Blue Light Filter via hyprsunset; RMB cycles 4500/3800/3000K)
                            Rectangle {
                                Layout.fillWidth: true
                                height: 50
                                radius: 12
                                color: sysState.eyeCareMode ? "#28f5b041" : (eyeM.containsMouse ? Theme.surfaceHover : Theme.cardBg)
                                border.width: 1
                                border.color: sysState.eyeCareMode ? Theme.yellow : Theme.borderDim

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 3
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: "󰛨"
                                        color: sysState.eyeCareMode ? Theme.yellow : Theme.fgDim
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 16
                                    }
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: sysState.eyeCareMode ? (sysState.eyeCareTemp + "K") : "EYE CARE"
                                        color: sysState.eyeCareMode ? Theme.yellow : Theme.fg
                                        font.family: Theme.font
                                        font.pixelSize: 9
                                    }
                                }

                                MouseArea {
                                    id: eyeM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: m => {
                                        if (m.button === Qt.RightButton) sysState.cycleEyeCareTemp();
                                        else sysState.toggleEyeCare();
                                    }
                                }
                            }

                            // AIRPLANE MODE
                            Rectangle {
                                Layout.fillWidth: true
                                height: 50
                                radius: 12
                                color: sysState.airplaneMode ? "#28ff2a55" : (airM.containsMouse ? Theme.surfaceHover : Theme.cardBg)
                                border.width: 1
                                border.color: sysState.airplaneMode ? Theme.nothingRed : Theme.borderDim

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 3
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: "󰀝"
                                        color: sysState.airplaneMode ? Theme.nothingRed : Theme.fgDim
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 16
                                    }
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: "AIRPLANE"
                                        color: sysState.airplaneMode ? Theme.nothingRed : Theme.fg
                                        font.family: Theme.font
                                        font.pixelSize: 9
                                    }
                                }

                                MouseArea {
                                    id: airM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: sysState.toggleAirplane()
                                }
                            }

                            // DO NOT DISTURB
                            Rectangle {
                                Layout.fillWidth: true
                                height: 50
                                radius: 12
                                color: sysState.dndMode ? "#28c084fc" : (dndM.containsMouse ? Theme.surfaceHover : Theme.cardBg)
                                border.width: 1
                                border.color: sysState.dndMode ? Theme.purple : Theme.borderDim

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 3
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: sysState.dndMode ? "󰂛" : "󰂚"
                                        color: sysState.dndMode ? Theme.purple : Theme.fgDim
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 16
                                    }
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: "DND"
                                        color: sysState.dndMode ? Theme.purple : Theme.fg
                                        font.family: Theme.font
                                        font.pixelSize: 9
                                    }
                                }

                                MouseArea {
                                    id: dndM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: sysState.toggleDnd()
                                }
                            }

                            // LOCATION PRIVACY
                            Rectangle {
                                Layout.fillWidth: true
                                height: 50
                                radius: 12
                                color: sysState.locationEnabled ? "#2200f0ff" : (locM.containsMouse ? Theme.surfaceHover : Theme.cardBg)
                                border.width: 1
                                border.color: sysState.locationEnabled ? Theme.cyan : Theme.borderDim

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 3
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: sysState.locationEnabled ? "󰍎" : "󰍏"
                                        color: sysState.locationEnabled ? Theme.cyan : Theme.fgDim
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 16
                                    }
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: "LOCATION"
                                        color: sysState.locationEnabled ? Theme.cyan : Theme.fg
                                        font.family: Theme.font
                                        font.pixelSize: 9
                                    }
                                }

                                MouseArea {
                                    id: locM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: sysState.toggleLocation()
                                }
                            }

                            // REGION SCREENSHOT
                            Rectangle {
                                Layout.fillWidth: true
                                height: 50
                                radius: 12
                                color: shotM.containsMouse ? Theme.surfaceHover : Theme.cardBg
                                border.width: 1
                                border.color: Theme.borderDim

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 3
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: "󰄀"
                                        color: Theme.cyan
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 16
                                    }
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: "SHOT"
                                        color: Theme.fg
                                        font.family: Theme.font
                                        font.pixelSize: 9
                                    }
                                }

                                MouseArea {
                                    id: shotM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: sysState.takeScreenshot()
                                }
                            }
                        }

                        // 2. Quick Shortcuts Row (Wallpaper Switcher + Notifications)
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Rectangle {
                                Layout.fillWidth: true
                                height: 42
                                radius: 12
                                color: wpBtnM.containsMouse ? Theme.surfaceHover : Theme.cardBg
                                border.width: 1
                                border.color: Theme.border

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    spacing: 8
                                    Text {
                                        text: "󰸉"
                                        color: Theme.cyan
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 16
                                    }
                                    Text {
                                        text: "WALLPAPERS"
                                        color: Theme.fg
                                        font.family: Theme.font
                                        font.pixelSize: 10
                                    }
                                }
                                MouseArea {
                                    id: wpBtnM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: sysState.toggleWallpaper()
                                }
                            }

                            Rectangle {
                                implicitWidth: 82
                                height: 42
                                radius: 12
                                color: noteBtnM.containsMouse ? Theme.surfaceHover : Theme.cardBg
                                border.width: 1
                                border.color: noteBtnM.containsMouse ? Theme.yellow : Theme.borderDim

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 5
                                    Text {
                                        text: "󰠮"
                                        color: Theme.yellow
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 15
                                    }
                                    Text {
                                        text: "NOTES"
                                        color: Theme.fg
                                        font.family: Theme.font
                                        font.pixelSize: 10
                                    }
                                }
                                MouseArea {
                                    id: noteBtnM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: m => sysState.spawnStickyNote(m.button === Qt.RightButton)
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                height: 42
                                radius: 12
                                color: nfBtnM.containsMouse ? Theme.surfaceHover : Theme.cardBg
                                border.width: 1
                                border.color: sysState.unreadCount > 0 ? Theme.nothingRed : Theme.borderDim

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    spacing: 8
                                    Text {
                                        text: "󰂚"
                                        color: sysState.unreadCount > 0 ? Theme.nothingRed : Theme.yellow
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 16
                                    }
                                    Text {
                                        text: "NOTIFS (" + sysState.notifications.length + ")"
                                        color: Theme.fg
                                        font.family: Theme.font
                                        font.pixelSize: 10
                                    }
                                }
                                MouseArea {
                                    id: nfBtnM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: sysState.openSidebar("notifs")
                                }
                            }
                        }

                        // 2.5. SWITCHABLE POMODORO <-> GPU SCREEN RECORDER CARD (Scroll or tap pill to flip!)
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: pomoCol.implicitHeight + 20
                            radius: 12
                            color: Theme.cardBg
                            border.width: 1
                            border.color: sysState.recState === "recording"
                                ? Theme.nothingRed
                                : (sysState.pomoRunning ? (sysState.pomoMode === "FOCUS" ? Theme.cyan : Theme.green) : Theme.borderDim)

                            MouseArea {
                                anchors.fill: parent
                                acceptedButtons: Qt.NoButton
                                onWheel: wheel => {
                                    if (wheel.angleDelta.y < 0) sysState.pomoShowRec = true;
                                    else if (wheel.angleDelta.y > 0) sysState.pomoShowRec = false;
                                }
                            }

                            ColumnLayout {
                                id: pomoCol
                                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 12 }
                                spacing: 8

                                // Header + View Switcher Pill (POMO ↕ REC)
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Text {
                                        text: sysState.pomoShowRec
                                            ? "⋮⋮ GPU // RECORDER"
                                            : ("⋮⋮ " + (sysState.pomoMode === "FOCUS" ? "FOCUS // POMODORO" : "BREAK // RECHARGE"))
                                        color: sysState.pomoShowRec
                                            ? (sysState.recState === "recording" ? Theme.nothingRed : Theme.cyan)
                                            : (sysState.pomoMode === "FOCUS" ? Theme.cyan : Theme.green)
                                        font.family: Theme.font
                                        font.pixelSize: 10
                                    }

                                    Item { Layout.fillWidth: true }

                                    // Nothing OS streak dots (shown in Pomodoro view)
                                    Row {
                                        visible: !sysState.pomoShowRec
                                        spacing: 4
                                        Repeater {
                                            model: 4
                                            delegate: Rectangle {
                                                width: 6
                                                height: 6
                                                radius: 3
                                                property bool filled: (sysState.pomoSessions % 4) > index || (sysState.pomoSessions > 0 && sysState.pomoSessions % 4 === 0)
                                                color: filled ? Theme.nothingRed : "transparent"
                                                border.width: 1
                                                border.color: filled ? Theme.nothingRed : Theme.fgMuted
                                            }
                                        }
                                    }

                                    // Switcher pill: REC ↕ / POMO ↕
                                    Rectangle {
                                        implicitWidth: recSwTxt.implicitWidth + 12
                                        height: 18
                                        radius: 6
                                        color: sysState.pomoShowRec ? Theme.nothingRed : Theme.surface
                                        border.width: 1
                                        border.color: sysState.pomoShowRec ? Theme.nothingRed : Theme.borderDim
                                        Text {
                                            id: recSwTxt
                                            anchors.centerIn: parent
                                            text: sysState.pomoShowRec ? "POMO ↕" : "REC ↕"
                                            color: sysState.pomoShowRec ? Theme.bgSolid : Theme.fgDim
                                            font.family: Theme.font
                                            font.pixelSize: 8
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: sysState.pomoShowRec = !sysState.pomoShowRec
                                        }
                                    }
                                }

                                // ── VIEW A: POMODORO TIMER ──
                                ColumnLayout {
                                    visible: !sysState.pomoShowRec
                                    Layout.fillWidth: true
                                    spacing: 8

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 10

                                        Text {
                                            text: sysState.pomoTimeStr
                                            color: sysState.pomoMode === "FOCUS" ? Theme.cyan : Theme.green
                                            font.family: Theme.fontDot
                                            font.pixelSize: 30
                                        }

                                        Item { Layout.fillWidth: true }

                                        ColumnLayout {
                                            spacing: 4
                                            Row {
                                                spacing: 4
                                                Repeater {
                                                    model: [
                                                        { id: "FOCUS", lbl: "25M" },
                                                        { id: "SHORT", lbl: "5M" },
                                                        { id: "LONG",  lbl: "15M" }
                                                    ]
                                                    delegate: Rectangle {
                                                        property bool sel: sysState.pomoMode === modelData.id
                                                        width: 36
                                                        height: 20
                                                        radius: 6
                                                        color: sel ? Theme.surfaceHover : Theme.surface
                                                        border.width: 1
                                                        border.color: sel ? Theme.cyan : Theme.borderDim
                                                        Text {
                                                            anchors.centerIn: parent
                                                            text: modelData.lbl
                                                            color: sel ? Theme.cyan : Theme.fgDim
                                                            font.family: Theme.font
                                                            font.pixelSize: 9
                                                        }
                                                        MouseArea {
                                                            anchors.fill: parent
                                                            cursorShape: Qt.PointingHandCursor
                                                            onClicked: sysState.pomoSetMode(modelData.id)
                                                        }
                                                    }
                                                }
                                            }
                                            Text {
                                                Layout.alignment: Qt.AlignRight
                                                text: "STREAK: " + sysState.pomoSessions + " DONE"
                                                color: Theme.fgMuted
                                                font.family: Theme.font
                                                font.pixelSize: 8
                                            }
                                        }
                                    }

                                    Rectangle {
                                        Layout.fillWidth: true
                                        height: 5
                                        radius: 2.5
                                        color: Theme.surface
                                        Rectangle {
                                            width: parent.width * sysState.pomoProgress
                                            height: parent.height
                                            radius: 2.5
                                            color: sysState.pomoMode === "FOCUS" ? Theme.nothingRed : Theme.green
                                            Behavior on width { NumberAnimation { duration: 250 } }
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 6

                                        Rectangle {
                                            Layout.fillWidth: true
                                            height: 26
                                            radius: 8
                                            color: sysState.pomoRunning ? Theme.surface : Theme.nothingRed
                                            border.width: 1
                                            border.color: Theme.nothingRed
                                            Text {
                                                anchors.centerIn: parent
                                                text: sysState.pomoRunning ? "PAUSE" : "START FOCUS"
                                                color: sysState.pomoRunning ? Theme.nothingRed : Theme.bgSolid
                                                font.family: Theme.font
                                                font.pixelSize: 10
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: sysState.pomoToggle()
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: 54
                                            height: 26
                                            radius: 8
                                            color: Theme.surface
                                            border.width: 1
                                            border.color: Theme.borderDim
                                            Text {
                                                anchors.centerIn: parent
                                                text: "RESET"
                                                color: Theme.fgDim
                                                font.family: Theme.font
                                                font.pixelSize: 9
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: sysState.pomoReset()
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: 88
                                            height: 26
                                            radius: 8
                                            color: pcBtnM.containsMouse ? Theme.surfaceHover : Theme.surface
                                            border.width: 1
                                            border.color: Theme.border
                                            Row {
                                                anchors.centerIn: parent
                                                spacing: 4
                                                Text { text: "󰥔"; color: Theme.cyan; font.family: Theme.fontIcon; font.pixelSize: 11; anchors.verticalCenter: parent.verticalCenter }
                                                Text { text: "PEACLOCK"; color: Theme.cyan; font.family: Theme.font; font.pixelSize: 9; anchors.verticalCenter: parent.verticalCenter }
                                            }
                                            MouseArea {
                                                id: pcBtnM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: m => sysState.launchPeaclock(m.button === Qt.RightButton)
                                            }
                                        }
                                    }
                                }

                                // ── VIEW B: GPU SCREEN RECORDER (Start / Pause / Stop & Save) ──
                                ColumnLayout {
                                    visible: sysState.pomoShowRec
                                    Layout.fillWidth: true
                                    spacing: 8

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 10

                                        Text {
                                            text: sysState.recTimeStr
                                            color: sysState.recState === "recording" ? Theme.nothingRed : (sysState.recState === "paused" ? Theme.yellow : Theme.fg)
                                            font.family: Theme.fontDot
                                            font.pixelSize: 30
                                        }

                                        Item { Layout.fillWidth: true }

                                        // Audio source selector pills (SYS | BOTH | MUTE)
                                        ColumnLayout {
                                            spacing: 4
                                            Row {
                                                spacing: 4
                                                Repeater {
                                                    model: [
                                                        { id: "sys",  lbl: "SYS" },
                                                        { id: "both", lbl: "+MIC" },
                                                        { id: "mute", lbl: "MUTE" }
                                                    ]
                                                    delegate: Rectangle {
                                                        property bool sel: sysState.recAudioMode === modelData.id
                                                        width: 38
                                                        height: 20
                                                        radius: 6
                                                        color: sel ? Theme.cyan : Theme.surface
                                                        border.width: 1
                                                        border.color: sel ? Theme.cyan : Theme.borderDim
                                                        opacity: sysState.recState === "idle" ? 1.0 : (sel ? 0.85 : 0.4)
                                                        Text {
                                                            anchors.centerIn: parent
                                                            text: modelData.lbl
                                                            color: sel ? Theme.bgSolid : Theme.fgDim
                                                            font.family: Theme.font
                                                            font.pixelSize: 8
                                                        }
                                                        MouseArea {
                                                            anchors.fill: parent
                                                            enabled: sysState.recState === "idle"
                                                            cursorShape: Qt.PointingHandCursor
                                                            onClicked: sysState.recAudioMode = modelData.id
                                                        }
                                                    }
                                                }
                                            }
                                            Text {
                                                Layout.alignment: Qt.AlignRight
                                                property string modeTag: sysState.recAudioMode === "both" ? "+MIC" : (sysState.recAudioMode === "sys" ? "SYS" : "MUTE")
                                                text: sysState.recState === "recording" ? ("● REC 60FPS • " + modeTag) : (sysState.recState === "paused" ? ("❚❚ PAUSED • " + modeTag) : ("READY • " + modeTag))
                                                color: sysState.recState === "recording" ? Theme.nothingRed : (sysState.recState === "paused" ? Theme.yellow : Theme.fgMuted)
                                                font.family: Theme.font
                                                font.pixelSize: 8
                                            }
                                        }
                                    }

                                    // Status / last saved file line
                                    Text {
                                        visible: sysState.recStatusMsg.length > 0
                                        Layout.fillWidth: true
                                        text: sysState.recStatusMsg
                                        color: sysState.recStatusMsg.indexOf("ERROR") !== -1 ? Theme.nothingRed : Theme.fgDim
                                        font.family: Theme.font
                                        font.pixelSize: 9
                                        elide: Text.ElideRight
                                    }

                                    // Controls when IDLE: START REC | VIDEOS
                                    RowLayout {
                                        visible: sysState.recState === "idle"
                                        Layout.fillWidth: true
                                        spacing: 6

                                        Rectangle {
                                            Layout.fillWidth: true
                                            height: 28
                                            radius: 8
                                            color: Theme.nothingRed
                                            Text {
                                                anchors.centerIn: parent
                                                text: "● START RECORDING"
                                                color: Theme.bgSolid
                                                font.family: Theme.font
                                                font.pixelSize: 10
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: sysState.recStart()
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: 56
                                            height: 28
                                            radius: 8
                                            color: sysState.webcamActive ? Theme.cyan : (camIdleM.containsMouse ? Theme.surfaceHover : Theme.surface)
                                            border.width: 1
                                            border.color: sysState.webcamActive ? Theme.cyan : Theme.borderDim
                                            Row {
                                                anchors.centerIn: parent
                                                spacing: 4
                                                Text { text: "󰄀"; color: sysState.webcamActive ? Theme.bgSolid : Theme.fgDim; font.family: Theme.fontIcon; font.pixelSize: 11; anchors.verticalCenter: parent.verticalCenter }
                                                Text { text: "CAM"; color: sysState.webcamActive ? Theme.bgSolid : Theme.fg; font.family: Theme.font; font.pixelSize: 9; anchors.verticalCenter: parent.verticalCenter }
                                            }
                                            MouseArea {
                                                id: camIdleM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: sysState.webcamToggle()
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: 74
                                            height: 28
                                            radius: 8
                                            color: vidM.containsMouse ? Theme.surfaceHover : Theme.surface
                                            border.width: 1
                                            border.color: Theme.borderDim
                                            Row {
                                                anchors.centerIn: parent
                                                spacing: 4
                                                Text { text: "󰉋"; color: Theme.cyan; font.family: Theme.fontIcon; font.pixelSize: 11; anchors.verticalCenter: parent.verticalCenter }
                                                Text { text: "VIDEOS"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 9; anchors.verticalCenter: parent.verticalCenter }
                                            }
                                            MouseArea {
                                                id: vidM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: sysState.recOpenVideos()
                                            }
                                        }
                                    }

                                    // Controls when RECORDING / PAUSED: PAUSE/RESUME | STOP & SAVE
                                    RowLayout {
                                        visible: sysState.recState !== "idle"
                                        Layout.fillWidth: true
                                        spacing: 6

                                        Rectangle {
                                            Layout.fillWidth: true
                                            height: 28
                                            radius: 8
                                            color: sysState.recState === "paused" ? Theme.yellow : Theme.surface
                                            border.width: 1
                                            border.color: Theme.yellow
                                            Text {
                                                anchors.centerIn: parent
                                                text: sysState.recState === "paused" ? "▶ RESUME" : "❚❚ PAUSE"
                                                color: sysState.recState === "paused" ? Theme.bgSolid : Theme.yellow
                                                font.family: Theme.font
                                                font.pixelSize: 10
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: sysState.recTogglePause()
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: 56
                                            height: 28
                                            radius: 8
                                            color: sysState.webcamActive ? Theme.cyan : (camRecM.containsMouse ? Theme.surfaceHover : Theme.surface)
                                            border.width: 1
                                            border.color: sysState.webcamActive ? Theme.cyan : Theme.borderDim
                                            Row {
                                                anchors.centerIn: parent
                                                spacing: 4
                                                Text { text: "󰄀"; color: sysState.webcamActive ? Theme.bgSolid : Theme.fgDim; font.family: Theme.fontIcon; font.pixelSize: 11; anchors.verticalCenter: parent.verticalCenter }
                                                Text { text: "CAM"; color: sysState.webcamActive ? Theme.bgSolid : Theme.fg; font.family: Theme.font; font.pixelSize: 9; anchors.verticalCenter: parent.verticalCenter }
                                            }
                                            MouseArea {
                                                id: camRecM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: sysState.webcamToggle()
                                            }
                                        }

                                        Rectangle {
                                            Layout.fillWidth: true
                                            height: 28
                                            radius: 8
                                            color: Theme.nothingRed
                                            Text {
                                                anchors.centerIn: parent
                                                text: "■ STOP & SAVE"
                                                color: Theme.bgSolid
                                                font.family: Theme.font
                                                font.pixelSize: 10
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: sysState.recStopSave()
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // 3. Battery + Circular Gauges + Sliders
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: sysCol.implicitHeight + 22
                            radius: 12
                            color: Theme.cardBg
                            border.width: 1
                            border.color: Theme.borderDim

                            ColumnLayout {
                                id: sysCol
                                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 12 }
                                spacing: 12

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 10
                                    Text {
                                        text: sysState.batStatus === "Charging" ? "󰂄" : "󰁹"
                                        color: sysState.batPct <= 20 ? Theme.red : Theme.green
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 22
                                    }
                                    ColumnLayout {
                                        spacing: 1
                                        Text {
                                            text: "BATTERY " + sysState.batPct + "%"
                                            color: Theme.fg
                                            font.family: Theme.font
                                            font.pixelSize: 12
                                        }
                                        Text {
                                            text: sysState.batStatus + (sysState.batWatts.length > 0 ? (" • " + sysState.batWatts) : "") + (sysState.ecoMode ? " • ECO" : "")
                                            color: sysState.ecoMode ? Theme.green : Theme.fgDim
                                            font.family: Theme.font
                                            font.pixelSize: 10
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignHCenter
                                    spacing: 16
                                    RingGauge { value: sysState.cpuPct;  label: "CPU";  ringColor: Theme.nothingRed }
                                    RingGauge { value: sysState.ramPct;  label: "RAM";  ringColor: Theme.cyan }
                                    RingGauge { value: sysState.diskPct; label: "DISK"; ringColor: Theme.green }
                                }

                                // Volume slider
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 10
                                    Text {
                                        text: sysState.volMuted ? "󰖁" : "󰕾"
                                        color: Theme.purple
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 14
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: sysState.toggleMute()
                                        }
                                    }
                                    Rectangle {
                                        id: volTrack
                                        Layout.fillWidth: true
                                        height: 8
                                        radius: 4
                                        color: Theme.surface
                                        Rectangle {
                                            width: Math.max(8, parent.width * Math.min(100, sysState.volPct) / 100)
                                            height: parent.height
                                            radius: 4
                                            color: Theme.purple
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            anchors.margins: -4
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: m => sysState.setVolume((m.x / volTrack.width) * 100)
                                            onPositionChanged: m => { if (pressed) sysState.setVolume((m.x / volTrack.width) * 100); }
                                        }
                                    }
                                    Text {
                                        text: sysState.volPct + "%"
                                        color: Theme.fgDim
                                        font.family: Theme.font
                                        font.pixelSize: 10
                                        Layout.preferredWidth: 32
                                        horizontalAlignment: Text.AlignRight
                                    }
                                }

                                // Brightness slider
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 10
                                    Text {
                                        text: "󰃠"
                                        color: Theme.yellow
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 14
                                    }
                                    Rectangle {
                                        id: briTrack
                                        Layout.fillWidth: true
                                        height: 8
                                        radius: 4
                                        color: Theme.surface
                                        Rectangle {
                                            width: Math.max(8, parent.width * Math.min(100, sysState.brightPct) / 100)
                                            height: parent.height
                                            radius: 4
                                            color: Theme.yellow
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            anchors.margins: -4
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: m => sysState.setBrightness((m.x / briTrack.width) * 100)
                                            onPositionChanged: m => { if (pressed) sysState.setBrightness((m.x / briTrack.width) * 100); }
                                        }
                                    }
                                    Text {
                                        text: sysState.brightPct + "%"
                                        color: Theme.fgDim
                                        font.family: Theme.font
                                        font.pixelSize: 10
                                        Layout.preferredWidth: 32
                                        horizontalAlignment: Text.AlignRight
                                    }
                                }
                            }
                        }

                        // 4. Core Temperature Card
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: tempCol.implicitHeight + 20
                            radius: 12
                            color: Theme.cardBg
                            border.width: 1
                            border.color: Theme.borderDim

                            ColumnLayout {
                                id: tempCol
                                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 12 }
                                spacing: 8

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: "CORE TEMPERATURE"
                                        color: Theme.fg
                                        font.family: Theme.font
                                        font.pixelSize: 11
                                    }
                                    Item { Layout.fillWidth: true }
                                    Rectangle {
                                        implicitWidth: pkgLbl.implicitWidth + 12
                                        height: 20
                                        radius: 5
                                        color: "#33ff2a55"
                                        Text {
                                            id: pkgLbl
                                            anchors.centerIn: parent
                                            text: sysState.pkgTemp + " °C"
                                            color: Theme.nothingRed
                                            font.family: Theme.font
                                            font.pixelSize: 10
                                        }
                                    }
                                }

                                Canvas {
                                    Layout.fillWidth: true
                                    height: 30
                                    property var pts: sysState.tempHistory
                                    onPtsChanged: requestPaint()
                                    onPaint: {
                                        let ctx = getContext("2d");
                                        ctx.reset();
                                        if (!pts || pts.length < 2) return;
                                        let stepX = width / (pts.length - 1);
                                        ctx.beginPath();
                                        for (let i = 0; i < pts.length; i++) {
                                            let norm = Math.max(0, Math.min(1, (pts[i] - 30) / 65));
                                            let x = i * stepX, y = height - norm * (height - 6) - 3;
                                            if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
                                        }
                                        ctx.strokeStyle = "#ff2a55";
                                        ctx.lineWidth = 2;
                                        ctx.stroke();
                                    }
                                }

                                GridLayout {
                                    Layout.fillWidth: true
                                    columns: 2
                                    rowSpacing: 5
                                    columnSpacing: 6
                                    Repeater {
                                        model: sysState.coreTemps
                                        delegate: Rectangle {
                                            Layout.fillWidth: true
                                            height: 22
                                            radius: 6
                                            color: Theme.surface
                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 8
                                                anchors.rightMargin: 8
                                                Text { text: modelData.label; color: Theme.fgDim; font.family: Theme.font; font.pixelSize: 10 }
                                                Item { Layout.fillWidth: true }
                                                Text { text: modelData.temp + " °C"; color: modelData.temp >= 75 ? Theme.red : Theme.cyan; font.family: Theme.font; font.pixelSize: 10 }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // 5. MUSIC PLAYER + LIVE VISUALIZER <-> LYRICS SWITCHABLE CARD (Scroll to switch!)
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: musicCol.implicitHeight + 20
                            radius: 12
                            color: Theme.cardBg
                            border.width: 1
                            border.color: sysState.isMusicPlaying ? Theme.border : Theme.borderDim

                            ColumnLayout {
                                id: musicCol
                                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 10 }
                                spacing: 10

                                // Mini header with VISUAL | LYRICS switcher pill (also responds to scroll wheel!)
                                Item {
                                    Layout.fillWidth: true
                                    height: 20

                                    MouseArea {
                                        anchors.fill: parent
                                        acceptedButtons: Qt.NoButton
                                        onWheel: wheel => {
                                            if (wheel.angleDelta.y < 0) sysState.musicShowLyrics = true;
                                            else if (wheel.angleDelta.y > 0) sysState.musicShowLyrics = false;
                                        }
                                    }

                                    RowLayout {
                                        anchors.fill: parent
                                        Text {
                                            text: sysState.musicShowLyrics ? "⋮⋮ LYRICS" : "⋮⋮ MEDIA // VISUAL"
                                            color: Theme.cyan
                                            font.family: Theme.font
                                            font.pixelSize: 9
                                        }
                                        Item { Layout.fillWidth: true }
                                        Rectangle {
                                            implicitWidth: swLbl.implicitWidth + 12
                                            height: 18
                                            radius: 6
                                            color: sysState.musicShowLyrics ? Theme.nothingRed : Theme.surface
                                            border.width: 1
                                            border.color: sysState.musicShowLyrics ? Theme.nothingRed : Theme.borderDim
                                            Text {
                                                id: swLbl
                                                anchors.centerIn: parent
                                                text: sysState.musicShowLyrics ? "VISUAL ↕" : "LYRICS ↕"
                                                color: sysState.musicShowLyrics ? Theme.bgSolid : Theme.fgDim
                                                font.family: Theme.font
                                                font.pixelSize: 8
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: sysState.musicShowLyrics = !sysState.musicShowLyrics
                                            }
                                        }
                                    }
                                }

                                // ── VIEW A: 16-BAR LIVE AUDIO SPECTRUM VISUALIZER (scroll down -> Lyrics!) ──
                                Item {
                                    visible: !sysState.musicShowLyrics
                                    Layout.fillWidth: true
                                    height: 52

                                    MouseArea {
                                        anchors.fill: parent
                                        acceptedButtons: Qt.NoButton
                                        onWheel: wheel => {
                                            if (wheel.angleDelta.y < 0) sysState.musicShowLyrics = true;
                                        }
                                    }

                                    Row {
                                        visible: !sysState.ecoMode
                                        anchors.fill: parent
                                        spacing: 4
                                        Repeater {
                                            model: 16
                                            delegate: Item {
                                                width: (parent.width - 15 * 4) / 16
                                                height: parent.height
                                                property real lvl: sysState.isMusicPlaying ? (sysState.audioBars[index] || 0.08) : 0.08

                                                Rectangle {
                                                    anchors.bottom: parent.bottom
                                                    anchors.left: parent.left
                                                    anchors.right: parent.right
                                                    height: Math.max(4, parent.height * parent.lvl)
                                                    radius: 2
                                                    gradient: Gradient {
                                                        GradientStop { position: 0.0; color: Theme.nothingRed }
                                                        GradientStop { position: 0.55; color: Theme.cyan }
                                                        GradientStop { position: 1.0; color: "#4400f0ff" }
                                                    }
                                                    Behavior on height { NumberAnimation { duration: 60 } }
                                                }
                                            }
                                        }
                                    }

                                    Text {
                                        visible: sysState.ecoMode
                                        anchors.centerIn: parent
                                        text: "󰌪 ECO MODE — VISUALIZER PAUSED (SCROLL FOR LYRICS)"
                                        color: Theme.green
                                        font.family: Theme.font
                                        font.pixelSize: 9
                                    }
                                }

                                // ── VIEW B: LIVE / SCROLLABLE LYRICS PANEL (scroll up at top -> Visualizer!) ──
                                Rectangle {
                                    visible: sysState.musicShowLyrics
                                    Layout.fillWidth: true
                                    height: 175
                                    radius: 8
                                    color: "#000000"
                                    border.width: 1
                                    border.color: Theme.borderDim
                                    clip: true

                                    Text {
                                        visible: sysState.lyricsStatus === "loading"
                                        anchors.centerIn: parent
                                        text: "FETCHING LYRICS..."
                                        color: "#ffffff"
                                        font.family: Theme.font
                                        font.pixelSize: 10
                                        font.bold: true
                                    }

                                    Text {
                                        visible: sysState.lyricsStatus === "none" || sysState.lyricsLines.length === 0
                                        anchors.centerIn: parent
                                        width: parent.width - 20
                                        horizontalAlignment: Text.AlignHCenter
                                        wrapMode: Text.WordWrap
                                        text: sysState.activePlayer && sysState.activePlayer.trackTitle
                                            ? "No lyrics found for this track.\n(Scroll up or tap VISUAL)"
                                            : "Play a song in Spotify / Firefox\nto view live lyrics."
                                        color: "#cccccc"
                                        font.family: Theme.font
                                        font.pixelSize: 10
                                        font.bold: true
                                    }

                                    ListView {
                                        id: lyricsList
                                        visible: sysState.lyricsLines.length > 0 && sysState.lyricsStatus !== "loading"
                                        anchors.fill: parent
                                        anchors.margins: 10
                                        spacing: 7
                                        model: sysState.lyricsLines
                                        clip: true
                                        boundsBehavior: Flickable.StopAtBounds

                                        // Auto-scroll to active synced line
                                        Connections {
                                            target: sysState
                                            function onActiveLyricIndexChanged() {
                                                if (sysState.activeLyricIndex >= 0 && sysState.musicShowLyrics) {
                                                    lyricsList.positionViewAtIndex(sysState.activeLyricIndex, ListView.Center);
                                                }
                                            }
                                        }

                                        // Scroll up at very top flips cleanly back to Visualizer
                                        MouseArea {
                                            anchors.fill: parent
                                            acceptedButtons: Qt.NoButton
                                            onWheel: wheel => {
                                                if (wheel.angleDelta.y > 0 && lyricsList.atYBeginning) {
                                                    sysState.musicShowLyrics = false;
                                                } else {
                                                    wheel.accepted = false;
                                                }
                                            }
                                        }

                                        delegate: Text {
                                            width: ListView.view.width
                                            property bool isCurrent: sysState.lyricsStatus === "synced" && index === sysState.activeLyricIndex
                                            text: modelData.text
                                            color: "#ffffff"
                                            font.family: Theme.font
                                            font.bold: true
                                            font.pixelSize: isCurrent ? 12 : 10
                                            wrapMode: Text.WordWrap
                                            horizontalAlignment: Text.AlignHCenter
                                            opacity: isCurrent ? 1.0 : (sysState.lyricsStatus === "synced" ? 0.62 : 0.95)
                                        }
                                    }
                                }

                                // Track info + Album Art + Playback Controls (also scroll to switch!)
                                Item {
                                    Layout.fillWidth: true
                                    height: 54

                                    MouseArea {
                                        anchors.fill: parent
                                        acceptedButtons: Qt.NoButton
                                        onWheel: wheel => {
                                            if (wheel.angleDelta.y < 0) sysState.musicShowLyrics = true;
                                            else if (wheel.angleDelta.y > 0) sysState.musicShowLyrics = false;
                                        }
                                    }

                                    RowLayout {
                                        anchors.fill: parent
                                        spacing: 12

                                        Rectangle {
                                            width: 50
                                            height: 50
                                            radius: 8
                                            color: Theme.surface
                                            clip: true

                                            Image {
                                                anchors.fill: parent
                                                source: sysState.activePlayer && sysState.activePlayer.trackArtUrl ? sysState.activePlayer.trackArtUrl : ""
                                                fillMode: Image.PreserveAspectCrop
                                                visible: status === Image.Ready
                                            }

                                            Text {
                                                anchors.centerIn: parent
                                                text: "󰎈"
                                                color: Theme.cyan
                                                font.family: Theme.fontIcon
                                                font.pixelSize: 22
                                                visible: !(sysState.activePlayer && sysState.activePlayer.trackArtUrl)
                                            }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 4

                                            Text {
                                                Layout.fillWidth: true
                                                text: sysState.activePlayer && sysState.activePlayer.trackTitle ? sysState.activePlayer.trackTitle : "NOTHING PLAYING"
                                                color: Theme.fg
                                                font.family: Theme.font
                                                font.pixelSize: 11
                                                elide: Text.ElideRight
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: sysState.activePlayer && sysState.activePlayer.trackArtist ? ("By " + sysState.activePlayer.trackArtist) : "Spotify / Firefox / mpv"
                                                color: Theme.fgDim
                                                font.family: Theme.font
                                                font.pixelSize: 10
                                                elide: Text.ElideRight
                                            }

                                            Row {
                                                spacing: 18
                                                Layout.topMargin: 2
                                                Text {
                                                    text: "󰒮"
                                                    color: Theme.fg
                                                    font.family: Theme.fontIcon
                                                    font.pixelSize: 14
                                                    MouseArea {
                                                        anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor
                                                        onClicked: if (sysState.activePlayer) sysState.activePlayer.previous()
                                                    }
                                                }
                                                Text {
                                                    text: sysState.isMusicPlaying ? "󰏤" : "󰐊"
                                                    color: Theme.cyan
                                                    font.family: Theme.fontIcon
                                                    font.pixelSize: 16
                                                    MouseArea {
                                                        anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor
                                                        onClicked: if (sysState.activePlayer) sysState.activePlayer.togglePlaying()
                                                    }
                                                }
                                                Text {
                                                    text: "󰒭"
                                                    color: Theme.fg
                                                    font.family: Theme.fontIcon
                                                    font.pixelSize: 14
                                                    MouseArea {
                                                        anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor
                                                        onClicked: if (sysState.activePlayer) sysState.activePlayer.next()
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ═══════════════════════════════════════════════
                // TAB 2: NOTIFICATIONS CENTER
                // ═══════════════════════════════════════════════
                ColumnLayout {
                    visible: sysState.sidebarTab === "notifs"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: "⋮⋮ NOTIFICATIONS"
                            color: Theme.cyan
                            font.family: Theme.fontDot
                            font.pixelSize: 14
                        }
                        Item { Layout.fillWidth: true }
                        Rectangle {
                            implicitWidth: clrTxt.implicitWidth + 16
                            height: 24
                            radius: 8
                            color: clrM.containsMouse ? Theme.nothingRed : Theme.surface
                            border.width: 1
                            border.color: Theme.nothingRed
                            Text {
                                id: clrTxt
                                anchors.centerIn: parent
                                text: "CLEAR ALL"
                                color: clrM.containsMouse ? Theme.bgSolid : Theme.nothingRed
                                font.family: Theme.font
                                font.pixelSize: 9
                            }
                            MouseArea {
                                id: clrM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: sysState.clearAllNotifs()
                            }
                        }
                    }

                    Item {
                        visible: sysState.notifications.length === 0
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Column {
                            anchors.centerIn: parent
                            spacing: 8
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "󰂛"
                                color: Theme.fgMuted
                                font.family: Theme.fontIcon
                                font.pixelSize: 36
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "ALL CAUGHT UP"
                                color: Theme.fgDim
                                font.family: Theme.font
                                font.pixelSize: 11
                            }
                        }
                    }

                    ListView {
                        visible: sysState.notifications.length > 0
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        model: sysState.notifications
                        spacing: 8
                        clip: true

                        delegate: Rectangle {
                            width: ListView.view.width
                            implicitHeight: nCol.implicitHeight + 18
                            radius: 12
                            color: Theme.cardBg
                            border.width: 1
                            border.color: Theme.borderDim

                            ColumnLayout {
                                id: nCol
                                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 10 }
                                spacing: 4

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: modelData.appName.toUpperCase()
                                        color: Theme.cyan
                                        font.family: Theme.font
                                        font.pixelSize: 9
                                    }
                                    Text {
                                        text: "• " + modelData.time
                                        color: Theme.fgMuted
                                        font.family: Theme.font
                                        font.pixelSize: 9
                                    }
                                    Item { Layout.fillWidth: true }
                                    Text {
                                        text: "✕"
                                        color: Theme.fgDim
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 11
                                        MouseArea {
                                            anchors.fill: parent; anchors.margins: -5; cursorShape: Qt.PointingHandCursor
                                            onClicked: sysState.dismissNotif(modelData.uid)
                                        }
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.summary
                                    color: Theme.fg
                                    font.family: Theme.font
                                    font.pixelSize: 11
                                    wrapMode: Text.WordWrap
                                }

                                Text {
                                    visible: modelData.body.length > 0
                                    Layout.fillWidth: true
                                    text: modelData.body
                                    color: Theme.fgDim
                                    font.family: Theme.font
                                    font.pixelSize: 10
                                    wrapMode: Text.WordWrap
                                    maximumLineCount: 4
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }
                }

                // ═══════════════════════════════════════════════
                // TAB 3: INLINE WI-FI MANAGER (with inline Password box!)
                // ═══════════════════════════════════════════════
                ColumnLayout {
                    visible: sysState.sidebarTab === "wifi"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Text {
                            text: "⋮⋮ WI-FI NETWORKS"
                            color: Theme.cyan
                            font.family: Theme.fontDot
                            font.pixelSize: 14
                        }
                        Item { Layout.fillWidth: true }
                        Rectangle {
                            implicitWidth: 62
                            height: 24
                            radius: 8
                            color: sysState.wifiEnabled ? "#2200f0ff" : Theme.surface
                            border.width: 1
                            border.color: sysState.wifiEnabled ? Theme.cyan : Theme.nothingRed
                            Text {
                                anchors.centerIn: parent
                                text: sysState.wifiEnabled ? "ON" : "OFF"
                                color: sysState.wifiEnabled ? Theme.cyan : Theme.nothingRed
                                font.family: Theme.font
                                font.pixelSize: 10
                            }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: sysState.toggleWifi()
                            }
                        }
                        Rectangle {
                            implicitWidth: 68
                            height: 24
                            radius: 8
                            color: rescanM.containsMouse ? Theme.surfaceHover : Theme.surface
                            border.width: 1
                            border.color: Theme.borderDim
                            Text {
                                anchors.centerIn: parent
                                text: sysState.wifiScanning ? "..." : "RESCAN"
                                color: Theme.fg
                                font.family: Theme.font
                                font.pixelSize: 9
                            }
                            MouseArea {
                                id: rescanM
                                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: sysState.scanWifi()
                            }
                        }
                    }

                    // Live status feedback banner
                    Rectangle {
                        visible: sysState.wifiStatusMsg.length > 0
                        Layout.fillWidth: true
                        implicitHeight: wStatTxt.implicitHeight + 12
                        radius: 8
                        color: sysState.wifiStatusMsg.indexOf("Error") !== -1 ? "#22ff2a55" : "#2200f0ff"
                        border.width: 1
                        border.color: sysState.wifiStatusMsg.indexOf("Error") !== -1 ? Theme.nothingRed : Theme.border

                        Text {
                            id: wStatTxt
                            anchors.fill: parent
                            anchors.margins: 6
                            text: sysState.wifiStatusMsg
                            color: sysState.wifiStatusMsg.indexOf("Error") !== -1 ? Theme.nothingRed : Theme.cyan
                            font.family: Theme.font
                            font.pixelSize: 10
                            wrapMode: Text.WordWrap
                        }
                    }

                    ListView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        model: sysState.wifiNetworks
                        spacing: 7
                        clip: true

                        delegate: Rectangle {
                            property bool isExpanded: sideWin.expandedWifiSsid === modelData.ssid
                            property bool needsPass: !modelData.inUse && !modelData.saved && modelData.security.length > 0 && modelData.security !== "--"

                            width: ListView.view.width
                            implicitHeight: wItemCol.implicitHeight + 16
                            radius: 12
                            color: modelData.inUse ? "#2200f0ff" : (wRowM.containsMouse ? Theme.surfaceHover : Theme.cardBg)
                            border.width: 1
                            border.color: modelData.inUse ? Theme.cyan : (isExpanded ? Theme.nothingRed : Theme.borderDim)

                            ColumnLayout {
                                id: wItemCol
                                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 8 }
                                spacing: 8

                                // Main network row
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Text {
                                        text: modelData.signal >= 70 ? "󰤨" : (modelData.signal >= 40 ? "󰤥" : "󰤢")
                                        color: modelData.inUse ? Theme.cyan : Theme.fgDim
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 15
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 1
                                        Text {
                                            Layout.fillWidth: true
                                            text: modelData.ssid
                                            color: modelData.inUse ? Theme.cyan : Theme.fg
                                            font.family: Theme.font
                                            font.pixelSize: 11
                                            elide: Text.ElideRight
                                        }
                                        Text {
                                            text: (modelData.inUse ? "CONNECTED" : (modelData.saved ? "SAVED" : (modelData.security || "OPEN"))) + " • " + modelData.signal + "%"
                                            color: modelData.inUse ? Theme.green : Theme.fgMuted
                                            font.family: Theme.font
                                            font.pixelSize: 9
                                        }
                                    }

                                    Text {
                                        visible: modelData.security.length > 0 && modelData.security !== "--"
                                        text: "󰌾"
                                        color: Theme.fgDim
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 11
                                    }

                                    // Disconnect pill if currently connected
                                    Rectangle {
                                        visible: modelData.inUse
                                        implicitWidth: 74
                                        height: 22
                                        radius: 7
                                        color: Theme.surface
                                        border.width: 1
                                        border.color: Theme.nothingRed
                                        Text {
                                            anchors.centerIn: parent
                                            text: "DISCONN"
                                            color: Theme.nothingRed
                                            font.family: Theme.font
                                            font.pixelSize: 9
                                        }
                                        MouseArea {
                                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                            onClicked: sysState.disconnectWifi()
                                        }
                                    }
                                }

                                // Click area on main row
                                MouseArea {
                                    id: wRowM
                                    visible: !modelData.inUse
                                    Layout.fillWidth: true
                                    height: 0
                                }

                                // INLINE PASSWORD SPACE for unknown secured networks!
                                ColumnLayout {
                                    visible: isExpanded && !modelData.inUse
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Rectangle {
                                        Layout.fillWidth: true
                                        height: 32
                                        radius: 8
                                        color: Theme.bgSolid
                                        border.width: 1
                                        border.color: passInput.activeFocus ? Theme.cyan : Theme.borderDim

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 8
                                            anchors.rightMargin: 8
                                            spacing: 6

                                            TextInput {
                                                id: passInput
                                                Layout.fillWidth: true
                                                color: Theme.fg
                                                font.family: Theme.font
                                                font.pixelSize: 11
                                                echoMode: sideWin.showWifiPass ? TextInput.Normal : TextInput.Password
                                                clip: true
                                                selectByMouse: true
                                                onAccepted: {
                                                    sysState.connectWifi(modelData.ssid, text);
                                                    text = "";
                                                    sideWin.expandedWifiSsid = "";
                                                }

                                                Text {
                                                    visible: passInput.text.length === 0
                                                    text: "Enter Wi-Fi password..."
                                                    color: Theme.fgMuted
                                                    font.family: Theme.font
                                                    font.pixelSize: 10
                                                    anchors.verticalCenter: parent.verticalCenter
                                                }
                                            }

                                            Text {
                                                text: sideWin.showWifiPass ? "󰈉" : "󰈈"
                                                color: Theme.fgDim
                                                font.family: Theme.fontIcon
                                                font.pixelSize: 13
                                                MouseArea {
                                                    anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor
                                                    onClicked: sideWin.showWifiPass = !sideWin.showWifiPass
                                                }
                                            }
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 6
                                        Rectangle {
                                            Layout.fillWidth: true
                                            height: 26
                                            radius: 8
                                            color: Theme.nothingRed
                                            Text {
                                                anchors.centerIn: parent
                                                text: "CONNECT"
                                                color: Theme.bgSolid
                                                font.family: Theme.font
                                                font.pixelSize: 10
                                            }
                                            MouseArea {
                                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    sysState.connectWifi(modelData.ssid, passInput.text);
                                                    passInput.text = "";
                                                    sideWin.expandedWifiSsid = "";
                                                }
                                            }
                                        }
                                        Rectangle {
                                            implicitWidth: 66
                                            height: 26
                                            radius: 8
                                            color: Theme.surface
                                            border.width: 1
                                            border.color: Theme.borderDim
                                            Text {
                                                anchors.centerIn: parent
                                                text: "CANCEL"
                                                color: Theme.fgDim
                                                font.family: Theme.font
                                                font.pixelSize: 9
                                            }
                                            MouseArea {
                                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                onClicked: sideWin.expandedWifiSsid = ""
                                            }
                                        }
                                    }
                                }
                            }

                            // Click handler on header area of each network card
                            MouseArea {
                                anchors { top: parent.top; left: parent.left; right: parent.right }
                                height: 46
                                visible: !modelData.inUse
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (needsPass) {
                                        if (sideWin.expandedWifiSsid === modelData.ssid) {
                                            sideWin.expandedWifiSsid = "";
                                        } else {
                                            sideWin.expandedWifiSsid = modelData.ssid;
                                            passInput.forceActiveFocus();
                                        }
                                    } else {
                                        sysState.connectWifi(modelData.ssid, "");
                                    }
                                }
                            }
                        }
                    }
                }

                // ═══════════════════════════════════════════════
                // TAB 4: INLINE BLUETOOTH MANAGER
                // ═══════════════════════════════════════════════
                ColumnLayout {
                    visible: sysState.sidebarTab === "bt"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Text {
                            text: "⋮⋮ BLUETOOTH"
                            color: Theme.purple
                            font.family: Theme.fontDot
                            font.pixelSize: 14
                        }
                        Item { Layout.fillWidth: true }
                        Rectangle {
                            implicitWidth: 54
                            height: 24
                            radius: 8
                            color: sysState.btEnabled ? "#22c084fc" : Theme.surface
                            border.width: 1
                            border.color: sysState.btEnabled ? Theme.purple : Theme.nothingRed
                            Text {
                                anchors.centerIn: parent
                                text: sysState.btEnabled ? "ON" : "OFF"
                                color: sysState.btEnabled ? Theme.purple : Theme.nothingRed
                                font.family: Theme.font
                                font.pixelSize: 10
                            }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: sysState.toggleBluetooth()
                            }
                        }
                        Rectangle {
                            implicitWidth: 66
                            height: 24
                            radius: 8
                            color: btScM.containsMouse ? Theme.surfaceHover : Theme.surface
                            border.width: 1
                            border.color: Theme.borderDim
                            Text {
                                anchors.centerIn: parent
                                text: sysState.btScanning ? "SCAN..." : "SCAN"
                                color: Theme.fg
                                font.family: Theme.font
                                font.pixelSize: 9
                            }
                            MouseArea {
                                id: btScM
                                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: sysState.scanBt()
                            }
                        }
                    }

                    Rectangle {
                        visible: sysState.btStatusMsg.length > 0
                        Layout.fillWidth: true
                        implicitHeight: bStatTxt.implicitHeight + 12
                        radius: 8
                        color: "#22c084fc"
                        border.width: 1
                        border.color: Theme.purple
                        Text {
                            id: bStatTxt
                            anchors.fill: parent
                            anchors.margins: 6
                            text: sysState.btStatusMsg
                            color: Theme.fg
                            font.family: Theme.font
                            font.pixelSize: 10
                            wrapMode: Text.WordWrap
                        }
                    }

                    Item {
                        visible: sysState.btDevices.length === 0
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Column {
                            anchors.centerIn: parent
                            spacing: 8
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "󰂯"
                                color: Theme.fgMuted
                                font.family: Theme.fontIcon
                                font.pixelSize: 36
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "TAP SCAN TO FIND DEVICES"
                                color: Theme.fgDim
                                font.family: Theme.font
                                font.pixelSize: 10
                            }
                        }
                    }

                    ListView {
                        visible: sysState.btDevices.length > 0
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        model: sysState.btDevices
                        spacing: 7
                        clip: true

                        delegate: Rectangle {
                            width: ListView.view.width
                            height: 52
                            radius: 12
                            color: modelData.connected ? "#22c084fc" : Theme.cardBg
                            border.width: 1
                            border.color: modelData.connected ? Theme.purple : Theme.borderDim

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 10

                                Text {
                                    text: modelData.connected ? "󰂱" : "󰂯"
                                    color: modelData.connected ? Theme.cyan : Theme.purple
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 16
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.name
                                        color: modelData.connected ? Theme.cyan : Theme.fg
                                        font.family: Theme.font
                                        font.pixelSize: 11
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        text: modelData.connected ? "CONNECTED" : (modelData.paired ? "PAIRED" : modelData.mac)
                                        color: modelData.connected ? Theme.green : Theme.fgMuted
                                        font.family: Theme.font
                                        font.pixelSize: 9
                                    }
                                }

                                Rectangle {
                                    implicitWidth: 78
                                    height: 26
                                    radius: 8
                                    color: modelData.connected ? Theme.surface : Theme.purple
                                    border.width: 1
                                    border.color: modelData.connected ? Theme.nothingRed : Theme.purple
                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.connected ? "DISCONN" : "CONNECT"
                                        color: modelData.connected ? Theme.nothingRed : Theme.bgSolid
                                        font.family: Theme.font
                                        font.pixelSize: 9
                                    }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (modelData.connected) sysState.disconnectBt(modelData.mac, modelData.name);
                                            else sysState.connectBt(modelData.mac, modelData.name);
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

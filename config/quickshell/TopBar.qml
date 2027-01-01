import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
    id: bar
    required property var sysState

    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: 34
    exclusiveZone: 34
    color: "transparent"

    property var createdWorkspaces: {
        let raw = Hyprland.workspaces.values;
        let list = [];
        for (let i = 0; i < raw.length; i++) {
            if (raw[i].id > 0) list.push(raw[i].id);
        }
        list.sort((a, b) => a - b);
        if (list.length === 0) list.push(1);
        return list;
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.barBg

        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 1
            color: Theme.borderDim
        }

        // ── LEFT: Arch Rofi + Dynamic Workspaces + Wallpaper Switcher + WIDE Live Audio Bars! ──
        RowLayout {
            anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
            spacing: 8

            // Arch icon -> Rofi launcher
            Rectangle {
                width: 24
                height: 24
                radius: 12
                color: archMouse.containsMouse ? Theme.surface : "transparent"
                border.width: archMouse.containsMouse ? 1 : 0
                border.color: Theme.border

                Text {
                    anchors.centerIn: parent
                    text: "󰣇"
                    color: Theme.cyan
                    font.family: Theme.fontIcon
                    font.pixelSize: 14
                }

                MouseArea {
                    id: archMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: sysState.runCmd(["rofi", "-show", "drun"])
                }
            }

            // Dynamic Workspace Dots (hover + scroll wheel to switch)
            Rectangle {
                implicitWidth: wsRow.implicitWidth + 16
                height: 22
                radius: 11
                color: Theme.surface
                border.width: 1
                border.color: Theme.borderDim

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.NoButton
                    onWheel: wheel => {
                        if (wheel.angleDelta.y > 0) Hyprland.dispatch("hl.dsp.focus({ workspace = 'e-1' })");
                        else if (wheel.angleDelta.y < 0) Hyprland.dispatch("hl.dsp.focus({ workspace = 'e+1' })");
                    }
                }

                Row {
                    id: wsRow
                    anchors.centerIn: parent
                    spacing: 7

                    Repeater {
                        model: bar.createdWorkspaces
                        delegate: Item {
                            property int wsId: modelData
                            property bool isActive: Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === wsId
                            width: isActive ? 18 : 9
                            height: 9
                            anchors.verticalCenter: parent.verticalCenter

                            Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

                            Rectangle {
                                anchors.fill: parent
                                radius: 4.5
                                color: isActive ? Theme.nothingRed : (dotMouse.containsMouse ? Theme.cyan : "transparent")
                                border.width: isActive ? 0 : 1.5
                                border.color: dotMouse.containsMouse ? Theme.cyan : Theme.fgDim
                            }

                            MouseArea {
                                id: dotMouse
                                anchors.fill: parent
                                anchors.margins: -5
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: { if (!isActive) Hyprland.dispatch("hl.dsp.focus({ workspace = " + wsId + " })"); }
                                onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + wsId + " })")
                                onWheel: wheel => {
                                    if (wheel.angleDelta.y > 0) Hyprland.dispatch("hl.dsp.focus({ workspace = 'e-1' })");
                                    else if (wheel.angleDelta.y < 0) Hyprland.dispatch("hl.dsp.focus({ workspace = 'e+1' })");
                                }
                            }
                        }
                    }
                }
            }

            // Wallpaper Switcher Button
            Rectangle {
                width: 24
                height: 22
                radius: 11
                color: sysState.wallpaperOpen ? "#3300f0ff" : (wpM.containsMouse ? Theme.surfaceHover : Theme.surface)
                border.width: 1
                border.color: sysState.wallpaperOpen ? Theme.cyan : Theme.borderDim

                Text {
                    anchors.centerIn: parent
                    text: "󰸉"
                    color: Theme.cyan
                    font.family: Theme.fontIcon
                    font.pixelSize: 12
                }

                MouseArea {
                    id: wpM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: sysState.toggleWallpaper()
                }
            }

            // WIDE Live Audio Visualizer Bars Pill on LEFT (16 bigger, wider bouncing bars!)
            Rectangle {
                visible: sysState.isMusicPlaying
                implicitWidth: vizRow.implicitWidth + 20
                height: 26
                radius: 13
                color: Theme.surface
                border.width: 1
                border.color: Theme.border

                Row {
                    id: vizRow
                    anchors.centerIn: parent
                    spacing: 10

                    // 16 Wide & Tall Live Audio Spectrum Bars (hidden in ECO mode to save battery!)
                    Row {
                        visible: !sysState.ecoMode
                        height: 20
                        spacing: 3
                        anchors.verticalCenter: parent.verticalCenter
                        Repeater {
                            model: 16
                            delegate: Item {
                                width: 4.5
                                height: 20
                                property real lvl: sysState.audioBars[index] || 0.14
                                Rectangle {
                                    anchors.bottom: parent.bottom
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    height: Math.max(4, 20 * parent.lvl)
                                    radius: 2
                                    gradient: Gradient {
                                        GradientStop { position: 0.0; color: Theme.nothingRed }
                                        GradientStop { position: 0.6; color: Theme.cyan }
                                        GradientStop { position: 1.0; color: Theme.cyan }
                                    }
                                    Behavior on height { NumberAnimation { duration: 55 } }
                                }
                            }
                        }
                    }

                    Text {
                        visible: sysState.ecoMode
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰎈"
                        color: Theme.green
                        font.family: Theme.fontIcon
                        font.pixelSize: 12
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: {
                            let t = sysState.activePlayer && sysState.activePlayer.trackTitle ? sysState.activePlayer.trackTitle : "";
                            return t.length > 22 ? (t.substring(0, 22) + "…") : t;
                        }
                        color: Theme.fg
                        font.family: Theme.font
                        font.pixelSize: 10
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: m => {
                        if (!sysState.activePlayer) return;
                        if (m.button === Qt.RightButton) sysState.activePlayer.next();
                        else sysState.activePlayer.togglePlaying();
                    }
                }
            }
        }

        // ── CENTER: Clickable Clock + Active Pomodoro Pill ──
        Row {
            anchors.centerIn: parent
            spacing: 8

            // Clock Pill
            Rectangle {
                width: clockRow.implicitWidth + 22
                height: 24
                radius: 12
                color: sysState.calendarOpen ? Theme.surface : (clockMouse.containsMouse ? Theme.surface : "transparent")
                border.width: sysState.calendarOpen ? 1 : 0
                border.color: Theme.border

                Row {
                    id: clockRow
                    anchors.centerIn: parent
                    spacing: 6
                    Text { text: "⋮"; color: Theme.nothingRed; font.family: Theme.fontIcon; font.pixelSize: 12 }
                    Text { text: sysState.timeStr; color: sysState.calendarOpen ? Theme.cyan : Theme.fg; font.family: Theme.font; font.pixelSize: 13 }
                    Text { text: "⋮"; color: Theme.nothingRed; font.family: Theme.fontIcon; font.pixelSize: 12 }
                }

                MouseArea {
                    id: clockMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: sysState.toggleCalendar()
                }
            }

            // Live GPU Screen Recorder Pill (appears when recording or paused!)
            Rectangle {
                visible: sysState.recState !== "idle"
                implicitWidth: recBarRow.implicitWidth + 14
                height: 24
                radius: 12
                color: sysState.recState === "recording" ? "#33ff2a55" : "#28f5b041"
                border.width: 1
                border.color: sysState.recState === "recording" ? Theme.nothingRed : Theme.yellow

                Row {
                    id: recBarRow
                    anchors.centerIn: parent
                    spacing: 5
                    Text {
                        text: sysState.recState === "recording" ? "●" : "❚❚"
                        color: sysState.recState === "recording" ? Theme.nothingRed : Theme.yellow
                        font.family: Theme.font
                        font.pixelSize: 10
                    }
                    Text {
                        text: "REC " + sysState.recTimeStr
                        color: Theme.fg
                        font.family: Theme.font
                        font.pixelSize: 10
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: m => {
                        if (m.button === Qt.RightButton) sysState.recStopSave();
                        else sysState.recTogglePause();
                    }
                }
            }

            // Live Pomodoro Pill (appears when active)
            Rectangle {
                visible: sysState.pomoRunning || sysState.pomoLeftSec < sysState.pomoTotalSec
                implicitWidth: pomoBarRow.implicitWidth + 14
                height: 24
                radius: 12
                color: sysState.pomoRunning ? "#22ff2a55" : Theme.surface
                border.width: 1
                border.color: sysState.pomoRunning ? (sysState.pomoMode === "FOCUS" ? Theme.nothingRed : Theme.green) : Theme.borderDim

                Row {
                    id: pomoBarRow
                    anchors.centerIn: parent
                    spacing: 5
                    Text {
                        text: sysState.pomoRunning ? "󰔟" : "󰏤"
                        color: sysState.pomoMode === "FOCUS" ? Theme.nothingRed : Theme.green
                        font.family: Theme.fontIcon
                        font.pixelSize: 12
                    }
                    Text {
                        text: sysState.pomoTimeStr
                        color: Theme.fg
                        font.family: Theme.font
                        font.pixelSize: 11
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: m => {
                        if (m.button === Qt.RightButton) sysState.openSidebar("dash");
                        else sysState.pomoToggle();
                    }
                }
            }
        }

        // ── RIGHT: Active Status Badges (ECO/EyeCare/Airplane), Bell, Wi-Fi, BT, Vol, RAM, Bat, Sidebar Orb ──
        RowLayout {
            anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
            spacing: 6

            // Active ECO badge (click to turn off!)
            Rectangle {
                visible: sysState.ecoMode
                implicitWidth: ecoTopRow.implicitWidth + 12
                height: 22
                radius: 11
                color: "#289ece6a"
                border.width: 1
                border.color: Theme.green
                Row {
                    id: ecoTopRow
                    anchors.centerIn: parent
                    spacing: 4
                    Text { text: "󰌪"; color: Theme.green; font.family: Theme.fontIcon; font.pixelSize: 11 }
                    Text { text: "ECO"; color: Theme.green; font.family: Theme.font; font.pixelSize: 9 }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: sysState.toggleEco()
                }
            }

            // Active Eye Care badge
            Rectangle {
                visible: sysState.eyeCareMode
                width: 22
                height: 22
                radius: 11
                color: "#28f5b041"
                border.width: 1
                border.color: Theme.yellow
                Text { anchors.centerIn: parent; text: "󰛨"; color: Theme.yellow; font.family: Theme.fontIcon; font.pixelSize: 12 }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: sysState.toggleEyeCare()
                }
            }

            // Active Airplane badge
            Rectangle {
                visible: sysState.airplaneMode
                width: 22
                height: 22
                radius: 11
                color: "#28ff2a55"
                border.width: 1
                border.color: Theme.nothingRed
                Text { anchors.centerIn: parent; text: "󰀝"; color: Theme.nothingRed; font.family: Theme.fontIcon; font.pixelSize: 12 }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: sysState.toggleAirplane()
                }
            }

            // Keep-Awake (Caffeine) Toggle Button — prevents auto-lock & sleep when ON!
            Rectangle {
                implicitWidth: awakeRow.implicitWidth + 12
                height: 22
                radius: 11
                color: sysState.keepAwakeMode ? "#2800f0ff" : (awakeM.containsMouse ? Theme.surfaceHover : Theme.surface)
                border.width: 1
                border.color: sysState.keepAwakeMode ? Theme.cyan : Theme.borderDim

                Row {
                    id: awakeRow
                    anchors.centerIn: parent
                    spacing: 4
                    Text {
                        text: sysState.keepAwakeMode ? "󰅶" : "󰛊"
                        color: sysState.keepAwakeMode ? Theme.cyan : Theme.fgDim
                        font.family: Theme.fontIcon
                        font.pixelSize: 12
                    }
                    Text {
                        visible: sysState.keepAwakeMode
                        text: "AWAKE"
                        color: Theme.cyan
                        font.family: Theme.font
                        font.pixelSize: 9
                    }
                }

                MouseArea {
                    id: awakeM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: sysState.toggleKeepAwake()
                }
            }

            // Notification Bell Pill
            Rectangle {
                implicitWidth: bellRow.implicitWidth + 12
                height: 22
                radius: 11
                color: (sysState.sidebarOpen && sysState.sidebarTab === "notifs") ? "#33ff2a55" : (bellM.containsMouse ? Theme.surfaceHover : Theme.surface)
                border.width: 1
                border.color: sysState.unreadCount > 0 ? Theme.nothingRed : Theme.borderDim

                Row {
                    id: bellRow
                    anchors.centerIn: parent
                    spacing: 4
                    Text {
                        text: sysState.unreadCount > 0 ? "󰂚" : "󰂜"
                        color: sysState.unreadCount > 0 ? Theme.nothingRed : Theme.fgDim
                        font.family: Theme.fontIcon
                        font.pixelSize: 12
                    }
                    Text {
                        visible: sysState.unreadCount > 0
                        text: sysState.unreadCount
                        color: Theme.nothingRed
                        font.family: Theme.font
                        font.pixelSize: 10
                    }
                }

                MouseArea {
                    id: bellM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: sysState.toggleSidebar("notifs")
                }
            }

            // Wi-Fi Pill
            Rectangle {
                implicitWidth: wifiRow.implicitWidth + 14
                height: 22
                radius: 11
                color: (sysState.sidebarOpen && sysState.sidebarTab === "wifi") ? "#2200f0ff" : (wifiM.containsMouse ? Theme.surfaceHover : Theme.surface)
                border.width: 1
                border.color: (sysState.wifiEnabled && sysState.wifiSsid !== "Offline") ? Theme.borderDim : Theme.nothingRed

                Row {
                    id: wifiRow
                    anchors.centerIn: parent
                    spacing: 5
                    Text {
                        text: (!sysState.wifiEnabled || sysState.wifiSsid === "Offline") ? "󰤭" : (sysState.wifiSignal >= 70 ? "󰤨" : (sysState.wifiSignal >= 40 ? "󰤥" : "󰤢"))
                        color: (sysState.wifiEnabled && sysState.wifiSsid !== "Offline") ? Theme.cyan : Theme.red
                        font.family: Theme.fontIcon
                        font.pixelSize: 12
                    }
                    Text {
                        text: sysState.wifiSsid.length > 10 ? (sysState.wifiSsid.substring(0, 10) + "…") : sysState.wifiSsid
                        color: Theme.fg
                        font.family: Theme.font
                        font.pixelSize: 10
                    }
                }

                MouseArea {
                    id: wifiM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: sysState.toggleSidebar("wifi")
                }
            }

            // Bluetooth Pill
            Rectangle {
                implicitWidth: btRow.implicitWidth + 12
                height: 22
                radius: 11
                color: (sysState.sidebarOpen && sysState.sidebarTab === "bt") ? "#22c084fc" : (btM.containsMouse ? Theme.surfaceHover : Theme.surface)
                border.width: 1
                border.color: Theme.borderDim

                Row {
                    id: btRow
                    anchors.centerIn: parent
                    spacing: 4
                    Text {
                        text: !sysState.btEnabled ? "󰂲" : (sysState.btDevice !== "" ? "󰂱" : "󰂯")
                        color: !sysState.btEnabled ? Theme.fgMuted : (sysState.btDevice !== "" ? Theme.cyan : Theme.purple)
                        font.family: Theme.fontIcon
                        font.pixelSize: 12
                    }
                    Text {
                        visible: sysState.btDevice !== ""
                        text: sysState.btDevice.length > 8 ? (sysState.btDevice.substring(0, 8) + "…") : sysState.btDevice
                        color: Theme.fg
                        font.family: Theme.font
                        font.pixelSize: 10
                    }
                }

                MouseArea {
                    id: btM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: sysState.toggleSidebar("bt")
                }
            }

            // Volume Pill
            Rectangle {
                implicitWidth: volRow.implicitWidth + 14
                height: 22
                radius: 11
                color: Theme.surface
                border.width: 1
                border.color: Theme.borderDim

                Row {
                    id: volRow
                    anchors.centerIn: parent
                    spacing: 5
                    Text { text: sysState.volMuted ? "󰖁" : "󰕾"; color: sysState.volMuted ? Theme.red : Theme.purple; font.family: Theme.fontIcon; font.pixelSize: 11 }
                    Text { text: sysState.volMuted ? "MUTE" : (sysState.volPct + "%"); color: Theme.fg; font.family: Theme.font; font.pixelSize: 10 }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: sysState.toggleMute()
                    onWheel: wheel => {
                        if (wheel.angleDelta.y > 0) sysState.setVolume(sysState.volPct + 5);
                        else sysState.setVolume(sysState.volPct - 5);
                    }
                }
            }

            // RAM Pill
            Rectangle {
                implicitWidth: memRow.implicitWidth + 14
                height: 22
                radius: 11
                color: Theme.surface
                border.width: 1
                border.color: Theme.borderDim

                Row {
                    id: memRow
                    anchors.centerIn: parent
                    spacing: 5
                    Text { text: "󰍛"; color: Theme.cyan; font.family: Theme.fontIcon; font.pixelSize: 11 }
                    Text { text: sysState.ramPct + "%"; color: Theme.fg; font.family: Theme.font; font.pixelSize: 10 }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: sysState.toggleSidebar("dash")
                }
            }

            // Battery Pill (pulses Nothing Red at <=20% discharging, Cyber Emerald at >=80% charging!)
            Rectangle {
                id: batPill
                property string bMode: sysState.batHudPreview !== "none" ? sysState.batHudPreview : sysState.batAlert
                property bool isAlert: bMode !== "none"
                property color alertCol: bMode === "low" ? "#ff2a55" : "#00ffaa"

                implicitWidth: batRow.implicitWidth + 14
                height: 22
                radius: 11
                color: isAlert ? (bMode === "low" ? "#38ff2a55" : "#2c00ffaa") : Theme.surface
                border.width: isAlert ? 1.5 : 1
                border.color: isAlert ? alertCol : Theme.borderDim

                SequentialAnimation on opacity {
                    running: batPill.isAlert && !sysState.ecoMode
                    loops: Animation.Infinite
                    NumberAnimation { to: 0.58; duration: 650; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1.0; duration: 650; easing.type: Easing.InOutSine }
                    onRunningChanged: { if (!running) batPill.opacity = 1.0; }
                }

                Row {
                    id: batRow
                    anchors.centerIn: parent
                    spacing: 5
                    Text {
                        text: batPill.bMode === "low" ? "󰂃" : (sysState.batStatus === "Charging" ? "󰂄" : "󰁹")
                        color: batPill.isAlert ? batPill.alertCol : (sysState.batPct <= 20 ? Theme.red : (sysState.batPct <= 50 ? Theme.yellow : Theme.green))
                        font.family: Theme.fontIcon
                        font.pixelSize: 11
                    }
                    Text {
                        text: batPill.bMode === "low"
                            ? (sysState.batPct + "% PLUG IN")
                            : (batPill.bMode === "high" ? (sysState.batPct + "% UNPLUG") : (sysState.batPct + "%"))
                        color: batPill.isAlert ? batPill.alertCol : Theme.fg
                        font.family: Theme.font
                        font.pixelSize: 10
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: sysState.toggleSidebar("dash")
                }
            }

            // Circular Power / Right-Sidebar Orb (opens full-height Right Sidebar!)
            Rectangle {
                width: 24
                height: 24
                radius: 12
                color: sysState.sidebarOpen ? "#33ff2a55" : (menuM.containsMouse ? Theme.surfaceHover : Theme.surface)
                border.width: 1.5
                border.color: sysState.sidebarOpen ? Theme.nothingRed : (menuM.containsMouse ? Theme.cyan : Theme.borderDim)

                Text {
                    anchors.centerIn: parent
                    text: "󰐥"
                    color: sysState.sidebarOpen ? Theme.nothingRed : Theme.red
                    font.family: Theme.fontIcon
                    font.pixelSize: 12
                }

                MouseArea {
                    id: menuM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: sysState.toggleSidebar("dash")
                }
            }
        }
    }
}

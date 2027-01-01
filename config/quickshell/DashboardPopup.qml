import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris

PanelWindow {
    id: dashWin
    required property var sysState

    visible: sysState.dashboardOpen
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        right: true
    }
    margins.top: 42
    margins.right: 10
    implicitWidth: 336
    implicitHeight: Math.max(540, mainCol.implicitHeight + 24)
    color: "transparent"

    property var activePlayer: {
        let list = Mpris.players.values;
        for (let i = 0; i < list.length; i++) {
            if (list[i].isPlaying) return list[i];
        }
        return list.length > 0 ? list[0] : null;
    }

    // Reusable Circular Gauge Component
    component RingGauge: Item {
        property int value: 0
        property string label: ""
        property color ringColor: Theme.accent
        implicitWidth: 74
        implicitHeight: 82

        Canvas {
            id: ringCanvas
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
                let cx = width / 2;
                let cy = height / 2;
                let r = 23;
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

    Rectangle {
        anchors.fill: parent
        radius: 16
        color: Theme.bg
        border.width: 1
        border.color: Theme.border

        ColumnLayout {
            id: mainCol
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: 12
            }
            spacing: 10

            // 1. PROFILE + POWER ACTIONS CARD
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 76
                radius: 12
                color: Theme.cardBg
                border.width: 1
                border.color: Theme.borderDim

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 12

                    Rectangle {
                        width: 50
                        height: 50
                        radius: 25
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
                            spacing: 10
                            Layout.topMargin: 2

                            Repeater {
                                model: [
                                    { icon: "󰌾", col: Theme.cyan,   cmd: ["hyprlock"] },
                                    { icon: "󰤄", col: Theme.purple, cmd: ["systemctl", "suspend"] },
                                    { icon: "󰜉", col: Theme.yellow, cmd: ["systemctl", "reboot"] },
                                    { icon: "󰐥", col: Theme.red,    cmd: ["systemctl", "poweroff"] }
                                ]
                                delegate: Rectangle {
                                    width: 26
                                    height: 20
                                    radius: 5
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
                                        onClicked: sysState.runCmd(modelData.cmd)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // 2. CONNECTIVITY QUICK TOGGLES (WI-FI + BLUETOOTH)
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                // Wi-Fi Quick Card (LMB: Rofi picker, RMB: toggle radio)
                Rectangle {
                    Layout.fillWidth: true
                    height: 46
                    radius: 12
                    color: wCardMouse.containsMouse ? Theme.surfaceHover : Theme.cardBg
                    border.width: 1
                    border.color: (sysState.wifiEnabled && sysState.wifiSsid !== "Offline") ? Theme.cyan : Theme.borderDim

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 8

                        Text {
                            text: (sysState.wifiEnabled && sysState.wifiSsid !== "Offline") ? "󰤨" : "󰤭"
                            color: (sysState.wifiEnabled && sysState.wifiSsid !== "Offline") ? Theme.cyan : Theme.red
                            font.family: Theme.fontIcon
                            font.pixelSize: 16
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                text: "WI-FI"
                                color: Theme.fgDim
                                font.family: Theme.font
                                font.pixelSize: 9
                            }
                            Text {
                                Layout.fillWidth: true
                                text: sysState.wifiSsid
                                color: Theme.fg
                                font.family: Theme.font
                                font.pixelSize: 11
                                elide: Text.ElideRight
                            }
                        }
                    }

                    MouseArea {
                        id: wCardMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) sysState.toggleWifi();
                            else sysState.openWifiMenu();
                        }
                    }
                }

                // Bluetooth Quick Card (LMB: toggle power, RMB: blueman-manager)
                Rectangle {
                    Layout.fillWidth: true
                    height: 46
                    radius: 12
                    color: bCardMouse.containsMouse ? Theme.surfaceHover : Theme.cardBg
                    border.width: 1
                    border.color: sysState.btEnabled ? Theme.purple : Theme.borderDim

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 8

                        Text {
                            text: !sysState.btEnabled ? "󰂲" : (sysState.btDevice !== "" ? "󰂱" : "󰂯")
                            color: sysState.btEnabled ? Theme.purple : Theme.fgMuted
                            font.family: Theme.fontIcon
                            font.pixelSize: 16
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                text: "BLUETOOTH"
                                color: Theme.fgDim
                                font.family: Theme.font
                                font.pixelSize: 9
                            }
                            Text {
                                Layout.fillWidth: true
                                text: !sysState.btEnabled ? "Off" : (sysState.btDevice !== "" ? sysState.btDevice : "On")
                                color: Theme.fg
                                font.family: Theme.font
                                font.pixelSize: 11
                                elide: Text.ElideRight
                            }
                        }
                    }

                    MouseArea {
                        id: bCardMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) sysState.openBluetoothManager();
                            else sysState.toggleBluetooth();
                        }
                    }
                }
            }

            // 3. BATTERY + CIRCULAR GAUGES + SLIDERS CARD
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: sysCol.implicitHeight + 22
                radius: 12
                color: Theme.cardBg
                border.width: 1
                border.color: Theme.borderDim

                ColumnLayout {
                    id: sysCol
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                        margins: 12
                    }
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
                                text: sysState.batStatus
                                color: Theme.fgDim
                                font.family: Theme.font
                                font.pixelSize: 10
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 14

                        RingGauge {
                            value: sysState.cpuPct
                            label: "CPU"
                            ringColor: Theme.nothingRed
                        }
                        RingGauge {
                            value: sysState.ramPct
                            label: "RAM"
                            ringColor: Theme.cyan
                        }
                        RingGauge {
                            value: sysState.diskPct
                            label: "DISK"
                            ringColor: Theme.green
                        }
                    }

                    // Volume Slider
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
                                onClicked: mouse => sysState.setVolume((mouse.x / volTrack.width) * 100)
                                onPositionChanged: mouse => {
                                    if (pressed) sysState.setVolume((mouse.x / volTrack.width) * 100);
                                }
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

                    // Brightness Slider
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
                                onClicked: mouse => sysState.setBrightness((mouse.x / briTrack.width) * 100)
                                onPositionChanged: mouse => {
                                    if (pressed) sysState.setBrightness((mouse.x / briTrack.width) * 100);
                                }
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

            // 4. CORE TEMPERATURE CARD
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: tempCol.implicitHeight + 20
                radius: 12
                color: Theme.cardBg
                border.width: 1
                border.color: Theme.borderDim

                ColumnLayout {
                    id: tempCol
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                        margins: 12
                    }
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
                        id: sparkCanvas
                        Layout.fillWidth: true
                        height: 34
                        property var pts: sysState.tempHistory
                        onPtsChanged: requestPaint()

                        onPaint: {
                            let ctx = getContext("2d");
                            ctx.reset();
                            if (!pts || pts.length < 2) return;
                            let minT = 30, maxT = 95;
                            let stepX = width / (pts.length - 1);

                            ctx.beginPath();
                            for (let i = 0; i < pts.length; i++) {
                                let x = i * stepX;
                                let norm = Math.max(0, Math.min(1, (pts[i] - minT) / (maxT - minT)));
                                let y = height - norm * (height - 6) - 3;
                                if (i === 0) ctx.moveTo(x, y);
                                else ctx.lineTo(x, y);
                            }
                            ctx.strokeStyle = "#ff2a55";
                            ctx.lineWidth = 2;
                            ctx.stroke();
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        rowSpacing: 6
                        columnSpacing: 6

                        Repeater {
                            model: sysState.coreTemps
                            delegate: Rectangle {
                                Layout.fillWidth: true
                                height: 24
                                radius: 6
                                color: Theme.surface

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8
                                    Text {
                                        text: modelData.label
                                        color: Theme.fgDim
                                        font.family: Theme.font
                                        font.pixelSize: 10
                                    }
                                    Item { Layout.fillWidth: true }
                                    Text {
                                        text: modelData.temp + " °C"
                                        color: modelData.temp >= 75 ? Theme.red : Theme.cyan
                                        font.family: Theme.font
                                        font.pixelSize: 10
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // 5. MUSIC PLAYER CARD (MPRIS)
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 76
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
                        radius: 8
                        color: Theme.surface
                        clip: true

                        Image {
                            anchors.fill: parent
                            source: dashWin.activePlayer && dashWin.activePlayer.trackArtUrl ? dashWin.activePlayer.trackArtUrl : ""
                            fillMode: Image.PreserveAspectCrop
                            visible: status === Image.Ready
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "󰎈"
                            color: Theme.cyan
                            font.family: Theme.fontIcon
                            font.pixelSize: 22
                            visible: !(dashWin.activePlayer && dashWin.activePlayer.trackArtUrl)
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        Text {
                            Layout.fillWidth: true
                            text: dashWin.activePlayer && dashWin.activePlayer.trackTitle ? dashWin.activePlayer.trackTitle : "NOTHING PLAYING"
                            color: Theme.fg
                            font.family: Theme.font
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: dashWin.activePlayer && dashWin.activePlayer.trackArtist ? ("By " + dashWin.activePlayer.trackArtist) : "Spotify / Firefox / mpv"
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
                                    anchors.fill: parent
                                    anchors.margins: -4
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: if (dashWin.activePlayer) dashWin.activePlayer.previous()
                                }
                            }

                            Text {
                                text: (dashWin.activePlayer && dashWin.activePlayer.isPlaying) ? "󰏤" : "󰐊"
                                color: Theme.cyan
                                font.family: Theme.fontIcon
                                font.pixelSize: 16
                                MouseArea {
                                    anchors.fill: parent
                                    anchors.margins: -4
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: if (dashWin.activePlayer) dashWin.activePlayer.togglePlaying()
                                }
                            }

                            Text {
                                text: "󰒭"
                                color: Theme.fg
                                font.family: Theme.fontIcon
                                font.pixelSize: 14
                                MouseArea {
                                    anchors.fill: parent
                                    anchors.margins: -4
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: if (dashWin.activePlayer) dashWin.activePlayer.next()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

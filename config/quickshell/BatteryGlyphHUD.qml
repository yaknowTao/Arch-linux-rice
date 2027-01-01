import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: hud
    required property var sysState

    property string activeMode: sysState.batHudPreview !== "none" ? sysState.batHudPreview : sysState.batAlert
    property bool isLow: activeMode === "low"
    property bool isShowing: sysState.batHudVisible && activeMode !== "none"

    visible: isShowing
    anchors {
        top: true
    }
    margins {
        top: 8
    }
    implicitWidth: 386
    implicitHeight: 62
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    color: "transparent"

    property color accent: isLow ? "#ff2a55" : "#00ffaa"
    property color accentDim: isLow ? "#30ff2a55" : "#2600ffaa"
    property int pulseStep: 0

    Timer {
        interval: 180
        running: hud.isShowing
        repeat: true
        onTriggered: hud.pulseStep = (hud.pulseStep + 1) % 6
    }

    Rectangle {
        id: card
        anchors.fill: parent
        radius: 16
        color: "#ee090c14"
        border.width: 1.5
        border.color: hud.accent

        // Subtle inner ambient glow strip along top
        Rectangle {
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
            height: 24
            radius: 15
            gradient: Gradient {
                GradientStop { position: 0.0; color: hud.accentDim }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        Row {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 12
            spacing: 12

            // Circular pulsing Nothing Glyph icon badge
            Rectangle {
                width: 36
                height: 36
                radius: 18
                anchors.verticalCenter: parent.verticalCenter
                color: hud.accentDim
                border.width: 1.5
                border.color: hud.accent

                Text {
                    anchors.centerIn: parent
                    text: hud.isLow ? "󰂃" : "󰂄"
                    color: hud.accent
                    font.family: Theme.fontIcon
                    font.pixelSize: 18
                }
            }

            // Text + Animated Nothing Glyph Dot-Matrix Bar
            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3
                width: 274

                Row {
                    spacing: 8
                    Text {
                        text: hud.isLow
                            ? ("POWER LOW  //  " + sysState.batPct + "%")
                            : ("CHARGE OPTIMAL  //  " + sysState.batPct + "%")
                        color: hud.accent
                        font.family: Theme.fontDot
                        font.pixelSize: 13
                    }
                }

                Text {
                    text: hud.isLow
                        ? "PLUG IN CHARGER TO PROTECT BATTERY"
                        : "UNPLUG CHARGER FOR BATTERY HEALTH"
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: 10
                }

                // 5-segment Nothing Phone Glyph pulsing dot bar
                Row {
                    spacing: 5
                    Repeater {
                        model: 5
                        delegate: Rectangle {
                            property bool lit: index <= hud.pulseStep && hud.pulseStep < 5
                            width: 46
                            height: 3
                            radius: 1.5
                            color: lit ? hud.accent : "#26ffffff"
                            Behavior on color { ColorAnimation { duration: 130 } }
                        }
                    }
                }
            }

            // Dismiss button
            Rectangle {
                width: 22
                height: 22
                radius: 11
                anchors.verticalCenter: parent.verticalCenter
                color: closeM.containsMouse ? "#33ffffff" : "#14ffffff"

                Text {
                    anchors.centerIn: parent
                    text: "✕"
                    color: Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: 10
                }

                MouseArea {
                    id: closeM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: sysState.dismissBatteryHud()
                }
            }
        }

        // Click anywhere on card to dismiss HUD quickly
        MouseArea {
            anchors.fill: parent
            z: -1
            cursorShape: Qt.PointingHandCursor
            onClicked: sysState.dismissBatteryHud()
        }
    }
}

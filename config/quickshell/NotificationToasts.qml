import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

// Floating Cyberpunk + Nothing OS Notification Toasts (top-right)
PanelWindow {
    id: toastWin
    required property var sysState

    visible: sysState.toastNotifs.length > 0
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        right: true
    }
    margins.top: 42
    margins.right: sysState.sidebarOpen ? 390 : 12
    implicitWidth: 320
    implicitHeight: Math.max(80, toastCol.implicitHeight + 8)
    color: "transparent"

    ColumnLayout {
        id: toastCol
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
        }
        spacing: 8

        Repeater {
            model: sysState.toastNotifs
            delegate: Rectangle {
                Layout.fillWidth: true
                implicitHeight: tInner.implicitHeight + 18
                radius: 12
                color: Theme.bg
                border.width: 1.5
                border.color: Theme.border

                // Nothing Red left accent strip
                Rectangle {
                    anchors {
                        left: parent.left
                        top: parent.top
                        bottom: parent.bottom
                        margins: 6
                    }
                    width: 3
                    radius: 2
                    color: Theme.nothingRed
                }

                ColumnLayout {
                    id: tInner
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                        topMargin: 9
                        leftMargin: 16
                        rightMargin: 10
                    }
                    spacing: 3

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
                                anchors.fill: parent
                                anchors.margins: -5
                                cursorShape: Qt.PointingHandCursor
                                onClicked: sysState.dismissToast(modelData.uid)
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
                        maximumLineCount: 3
                        elide: Text.ElideRight
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    z: -1
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        sysState.dismissToast(modelData.uid);
                        sysState.openSidebar("notifs");
                    }
                }
            }
        }
    }
}

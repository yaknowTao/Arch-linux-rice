import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

// 43pr-inspired Coverflow Vertical-Slice Wallpaper Switcher (with awww grow transition + click-outside-to-close)
PanelWindow {
    id: wpWin
    required property var sysState

    visible: sysState.wallpaperOpen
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

    property int selectedIndex: 0

    onVisibleChanged: {
        if (visible) {
            focusTrap.forceActiveFocus();
            if (selectedIndex >= sysState.wallpapers.length) selectedIndex = 0;
        }
    }

    function baseName(path) {
        if (!path) return "";
        let idx = path.lastIndexOf("/");
        return idx >= 0 ? path.substring(idx + 1) : path;
    }

    function stepSelection(delta) {
        let count = sysState.wallpapers.length;
        if (count === 0) return;
        selectedIndex = (selectedIndex + delta + count) % count;
    }

    function applySelected() {
        let list = sysState.wallpapers;
        if (selectedIndex >= 0 && selectedIndex < list.length) {
            sysState.applyWallpaper(list[selectedIndex]);
            sysState.closeAll();
        }
    }

    // Subtle dark scrim + click anywhere outside slices to dismiss
    Rectangle {
        id: focusTrap
        anchors.fill: parent
        color: "#66080a10"
        focus: true

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                sysState.closeAll();
                event.accepted = true;
            } else if (event.key === Qt.Key_Right || event.key === Qt.Key_L || event.key === Qt.Key_J) {
                wpWin.stepSelection(1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Left || event.key === Qt.Key_H || event.key === Qt.Key_K) {
                wpWin.stepSelection(-1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                wpWin.applySelected();
                event.accepted = true;
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: sysState.closeAll()
            onWheel: wheel => {
                if (wheel.angleDelta.y < 0) wpWin.stepSelection(1);
                else if (wheel.angleDelta.y > 0) wpWin.stepSelection(-1);
            }
        }

        // Centered Coverflow Slice Strip
        Item {
            id: stripWrap
            anchors.centerIn: parent
            width: Math.min(parent.width - 80, Math.max(360, sliceRow.implicitWidth + 40))
            height: 410

            // Catch clicks on the strip container so backdrop doesn't close
            MouseArea {
                anchors.fill: parent
                onWheel: wheel => {
                    if (wheel.angleDelta.y < 0) wpWin.stepSelection(1);
                    else if (wheel.angleDelta.y > 0) wpWin.stepSelection(-1);
                }
            }

            // Header badge
            Rectangle {
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                implicitWidth: titleTxt.implicitWidth + 28
                height: 28
                radius: 14
                color: Theme.cardBg
                border.width: 1
                border.color: Theme.border

                Text {
                    id: titleTxt
                    anchors.centerIn: parent
                    text: "⋮⋮  WALLPAPER // SWITCHER  (" + sysState.wallpapers.length + ")  ⋮⋮"
                    color: Theme.cyan
                    font.family: Theme.fontDot
                    font.pixelSize: 12
                }
            }

            // Tapered vertical wallpaper slices (center slice largest, outer slices taper down like 43pr's video)
            Row {
                id: sliceRow
                anchors.centerIn: parent
                spacing: 8

                Repeater {
                    model: sysState.wallpapers
                    delegate: Item {
                        property int dist: Math.abs(index - wpWin.selectedIndex)
                        property bool isSel: index === wpWin.selectedIndex
                        property real sliceH: isSel ? 310 : Math.max(150, 290 - dist * 34)
                        property real sliceW: isSel ? 128 : Math.max(54, 102 - dist * 12)

                        visible: dist <= 6
                        width: sliceW
                        height: 320
                        anchors.verticalCenter: parent.verticalCenter

                        Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                        Rectangle {
                            anchors.centerIn: parent
                            width: parent.width
                            height: parent.sliceH
                            radius: 6
                            color: Theme.surface
                            clip: true
                            opacity: parent.isSel ? 1.0 : Math.max(0.45, 0.92 - parent.dist * 0.11)
                            border.width: parent.isSel ? 2 : 1
                            border.color: parent.isSel ? Theme.cyan : Theme.borderDim

                            Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                            Behavior on opacity { NumberAnimation { duration: 180 } }

                            Image {
                                anchors.fill: parent
                                source: "file://" + modelData
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                sourceSize.height: 360
                            }

                            // Nothing Red active bottom indicator bar
                            Rectangle {
                                visible: parent.parent.isSel
                                anchors {
                                    left: parent.left
                                    right: parent.right
                                    bottom: parent.bottom
                                }
                                height: 3
                                color: Theme.nothingRed
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: wpWin.selectedIndex = index
                                onClicked: {
                                    wpWin.selectedIndex = index;
                                    wpWin.applySelected();
                                }
                                onWheel: wheel => {
                                    if (wheel.angleDelta.y < 0) wpWin.stepSelection(1);
                                    else if (wheel.angleDelta.y > 0) wpWin.stepSelection(-1);
                                }
                            }
                        }
                    }
                }
            }

            // Bottom active filename + hints pill
            Rectangle {
                anchors.bottom: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                implicitWidth: footTxt.implicitWidth + 26
                height: 26
                radius: 13
                color: Theme.cardBg
                border.width: 1
                border.color: Theme.borderDim

                Text {
                    id: footTxt
                    anchors.centerIn: parent
                    text: sysState.wallpapers.length > 0
                        ? (wpWin.baseName(sysState.wallpapers[wpWin.selectedIndex]) + "  •  Click / Enter to apply  •  Scroll / Esc")
                        : "Add images to ~/Downloads/wallpapers/"
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: 10
                }
            }
        }
    }
}

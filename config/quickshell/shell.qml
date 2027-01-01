import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    id: root

    SysState {
        id: sysState
    }

    TopBar {
        sysState: sysState
    }

    Sidebar {
        sysState: sysState
    }

    CalendarPopup {
        sysState: sysState
    }

    WallpaperSwitcher {
        sysState: sysState
    }

    NotificationToasts {
        sysState: sysState
    }

    BatteryGlyphHUD {
        sysState: sysState
    }

    IpcHandler {
        target: "rice"
        function toggleDashboard(): void { sysState.toggleSidebar("dash"); }
        function toggleNotifs(): void    { sysState.toggleSidebar("notifs"); }
        function toggleWifi(): void      { sysState.toggleSidebar("wifi"); }
        function toggleBt(): void        { sysState.toggleSidebar("bt"); }
        function toggleCalendar(): void  { sysState.toggleCalendar(); }
        function toggleWallpaper(): void { sysState.toggleWallpaper(); }
        function reloadColors(): void    { sysState.loadColors(); }
        function toggleEco(): void       { sysState.toggleEco(); }
        function testBatteryLow(): void  { sysState.previewBatteryAlert("low"); }
        function testBatteryHigh(): void { sysState.previewBatteryAlert("high"); }
        function clearBatteryAlert(): void { sysState.dismissBatteryHud(); }
    }
}

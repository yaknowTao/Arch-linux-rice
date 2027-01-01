import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Notifications

Item {
    id: root
    visible: false

    // Overlay visibility state (mutually exclusive, with click-outside closeAll)
    property bool sidebarOpen: false
    property string sidebarTab: "dash" // "dash" | "notifs" | "wifi" | "bt"
    property bool calendarOpen: false
    property bool wallpaperOpen: false

    // System identity & clock
    property string userName: "melancholic"
    property string timeStr: "00:00:00"
    property string dateStr: ""
    property string uptimeStr: "up ..."

    // Hardware telemetry
    property int cpuPct: 0
    property int ramPct: 0
    property string ramText: ""
    property int diskPct: 0
    property int batPct: 100
    property string batStatus: "Full"
    property string batWatts: ""

    // Battery threshold alert engine (<=20% discharging = "low", >=80% charging = "high")
    property string batAlert: "none"       // "none" | "low" | "high"
    property bool batHudVisible: false
    property string batHudPreview: "none"  // temporary preview via IPC
    property bool _batInitDone: false

    // Quick Controls state: Battery Saver (ECO), Eye Care, Airplane, DND, Location, Keep-Awake
    property bool ecoMode: false
    property bool eyeCareMode: false
    property int eyeCareTemp: 3800
    property bool airplaneMode: false
    property bool dndMode: false
    property bool locationEnabled: false
    property bool keepAwakeMode: false
    property int volPct: 50
    property bool volMuted: false
    property int brightPct: 70

    // Temperatures
    property int pkgTemp: 0
    property var coreTemps: []
    property var tempHistory: [45, 46, 47, 46, 48, 47, 49, 48, 47, 46, 48, 49]

    // Wi-Fi state & inline manager
    property bool wifiEnabled: true
    property string wifiSsid: "Offline"
    property int wifiSignal: 0
    property var wifiNetworks: []
    property bool wifiScanning: false
    property string wifiStatusMsg: ""
    property var _savedWifiSet: ({})
    property var _wifiScanBuf: []

    // Bluetooth state & inline manager
    property bool btEnabled: false
    property string btDevice: ""
    property var btDevices: []
    property bool btScanning: false
    property string btStatusMsg: ""
    property var _btScanBuf: []

    // Wallpapers
    property var wallpapers: []
    property string activeWallpaper: ""
    property var _wpScanBuf: []

    // Notifications (native NotificationServer)
    property var notifications: []
    property var toastNotifs: []
    property int unreadCount: 0
    property int _notifSeq: 1

    // Live audio visualizer bars (16 normalized floats 0..1)
    property var audioBars: [0.1, 0.15, 0.2, 0.25, 0.2, 0.15, 0.1, 0.15, 0.2, 0.25, 0.2, 0.15, 0.1, 0.15, 0.2, 0.1]

    // Pomodoro Focus Timer Engine + Switchable GPU Screen Recorder
    property bool pomoShowRec: false    // false = Pomodoro, true = GPU Screen Recorder
    property string recState: "idle"    // "idle" | "recording" | "paused"
    property int recSeconds: 0
    property string recAudioMode: "both" // "sys" | "both" | "mute"
    property string recStatusMsg: ""
    property string recTimeStr: {
        let m = Math.floor(recSeconds / 60);
        let s = recSeconds % 60;
        return String(m).padStart(2, "0") + ":" + String(s).padStart(2, "0");
    }

    function recStart() {
        if (recState !== "idle") return;
        recStatusMsg = "Starting...";
        recSeconds = 0;
        recProc.command = ["/home/melancholic/.local/bin/gsr-control", "start", recAudioMode];
        recProc.running = true;
    }

    function recTogglePause() {
        if (recState === "idle") return;
        recProc.command = ["/home/melancholic/.local/bin/gsr-control", "pause"];
        recProc.running = true;
    }

    function recStopSave() {
        if (recState === "idle") return;
        recStatusMsg = "Saving MP4...";
        recProc.command = ["/home/melancholic/.local/bin/gsr-control", "stop"];
        recProc.running = true;
    }

    function recOpenVideos() {
        closeAll();
        runCmd(["xdg-open", "/home/melancholic/Videos"]);
    }

    // Floating Picture-in-Picture Webcam Overlay
    property bool webcamActive: false

    function webcamToggle() {
        camProc.command = ["/home/melancholic/.config/hypr/scripts/webcam-pip", "toggle"];
        camProc.running = true;
    }

    function webcamRefresh() {
        camProc.command = ["/home/melancholic/.config/hypr/scripts/webcam-pip", "status"];
        camProc.running = true;
    }

    function spawnStickyNote(restoreAll) {
        closeAll();
        runCmd(["/home/melancholic/.config/hypr/scripts/sticky-notes", restoreAll ? "restore" : "new"]);
    }

    Process {
        id: camProc
        stdout: SplitParser {
            onRead: data => {
                let ln = data.trim();
                if (ln === "ON") root.webcamActive = true;
                else if (ln === "OFF") root.webcamActive = false;
                else if (ln.startsWith("ERROR:")) {
                    root.webcamActive = false;
                    root.recStatusMsg = ln;
                }
            }
        }
    }

    Timer {
        interval: 1000
        running: root.recState === "recording"
        repeat: true
        onTriggered: root.recSeconds += 1
    }

    Process {
        id: recProc
        stdout: SplitParser {
            onRead: data => {
                let ln = data.trim();
                if (ln.startsWith("RECORDING")) {
                    root.recState = "recording";
                    let idx = ln.indexOf(":");
                    root.recStatusMsg = idx !== -1 ? ("REC • " + ln.substring(idx + 1)) : "Recording...";
                } else if (ln === "PAUSED") {
                    root.recState = "paused";
                    root.recStatusMsg = "Paused";
                } else if (ln.startsWith("SAVED:")) {
                    root.recState = "idle";
                    root.recSeconds = 0;
                    root.recStatusMsg = "Saved: " + ln.substring(6);
                } else if (ln === "ALREADY_RUNNING") {
                    root.recState = "recording";
                    root.recStatusMsg = "Recording...";
                } else if (ln === "IDLE" || ln === "STOPPED") {
                    root.recState = "idle";
                    root.recSeconds = 0;
                    root.recStatusMsg = "";
                } else if (ln.startsWith("ERROR:")) {
                    root.recState = "idle";
                    root.recSeconds = 0;
                    root.recStatusMsg = ln;
                }
            }
        }
    }

    // Pomodoro Focus Timer Engine
    property string pomoMode: "FOCUS"   // "FOCUS" | "SHORT" | "LONG"
    property int pomoTotalSec: 25 * 60
    property int pomoLeftSec: 25 * 60
    property bool pomoRunning: false
    property int pomoSessions: 0
    property string pomoTimeStr: {
        let m = Math.floor(pomoLeftSec / 60);
        let s = pomoLeftSec % 60;
        return String(m).padStart(2, "0") + ":" + String(s).padStart(2, "0");
    }
    property real pomoProgress: pomoTotalSec > 0 ? Math.max(0, Math.min(1, 1.0 - (pomoLeftSec / pomoTotalSec))) : 0

    function pomoSetMode(mode) {
        pomoRunning = false;
        pomoMode = mode;
        if (mode === "SHORT") pomoTotalSec = 5 * 60;
        else if (mode === "LONG") pomoTotalSec = 15 * 60;
        else pomoTotalSec = 25 * 60;
        pomoLeftSec = pomoTotalSec;
    }

    function pomoToggle() {
        pomoRunning = !pomoRunning;
    }

    function pomoReset() {
        pomoRunning = false;
        pomoLeftSec = pomoTotalSec;
    }

    function launchPeaclock(timerMode) {
        closeAll();
        if (timerMode) {
            runCmd(["alacritty", "--class", "peaclock-float", "-e", "/home/melancholic/.local/bin/peaclock", "--config", "/home/melancholic/.config/peaclock/config", "--mode", "timer"]);
        } else {
            runCmd(["alacritty", "--class", "peaclock-float", "-e", "/home/melancholic/.local/bin/peaclock", "--config", "/home/melancholic/.config/peaclock/config"]);
        }
    }

    Timer {
        interval: 1000
        running: root.pomoRunning
        repeat: true
        onTriggered: {
            if (root.pomoLeftSec > 1) {
                root.pomoLeftSec -= 1;
            } else {
                root.pomoRunning = false;
                if (root.pomoMode === "FOCUS") {
                    root.pomoSessions += 1;
                    let nextBreak = (root.pomoSessions % 4 === 0) ? "LONG" : "SHORT";
                    let mins = nextBreak === "LONG" ? "15" : "5";
                    root.runCmd(["notify-send", "-a", "POMODORO", "FOCUS COMPLETE (" + root.pomoSessions + ")", "Session done! Take a " + mins + "-minute break."]);
                    root.pomoSetMode(nextBreak);
                } else {
                    root.runCmd(["notify-send", "-a", "POMODORO", "BREAK OVER", "Ready for your next 25-minute focus sprint!"]);
                    root.pomoSetMode("FOCUS");
                }
            }
        }
    }

    property var activePlayer: {
        let list = Mpris.players.values;
        for (let i = 0; i < list.length; i++) {
            if (list[i].isPlaying) return list[i];
        }
        return list.length > 0 ? list[0] : null;
    }
    property bool isMusicPlaying: activePlayer !== null && activePlayer.isPlaying
    property string currentTrackKey: activePlayer ? ((activePlayer.trackArtist || "") + "|" + (activePlayer.trackTitle || "")) : ""

    // Lyrics state for Sidebar Music Widget (scroll to flip Visualizer <-> Lyrics)
    property bool musicShowLyrics: false
    property string lyricsStatus: "none"   // "loading" | "synced" | "plain" | "none"
    property var lyricsLines: []
    property int activeLyricIndex: -1

    onCurrentTrackKeyChanged: {
        lyricsLines = [];
        activeLyricIndex = -1;
        if (!activePlayer || !activePlayer.trackTitle || activePlayer.trackTitle.trim().length === 0) {
            lyricsStatus = "none";
            return;
        }
        fetchLyricsForCurrent();
    }

    function fetchLyricsForCurrent() {
        if (!activePlayer || !activePlayer.trackTitle) return;
        lyricsStatus = "loading";
        lyricsProc.buf = "";
        lyricsProc.command = [
            "/home/melancholic/.local/bin/fetch-lyrics",
            activePlayer.trackArtist || "",
            activePlayer.trackTitle || ""
        ];
        lyricsProc.running = false;
        lyricsProc.running = true;
    }

    Process {
        id: lyricsProc
        property string buf: ""
        stdout: SplitParser {
            splitMarker: ""
            onRead: d => { lyricsProc.buf += d; }
        }
        onExited: (code, status) => {
            if (code === 0 && lyricsProc.buf.trim().length > 0) {
                try {
                    let parsed = JSON.parse(lyricsProc.buf);
                    root.lyricsStatus = parsed.status || "none";
                    root.lyricsLines = parsed.lines || [];
                } catch (e) {
                    root.lyricsStatus = "none";
                    root.lyricsLines = [];
                }
            } else {
                root.lyricsStatus = "none";
                root.lyricsLines = [];
            }
            lyricsProc.buf = "";
        }
    }

    // Track synced lyric line highlight every 400ms while playing & lyrics are synced
    Timer {
        interval: 400
        running: root.isMusicPlaying && root.lyricsStatus === "synced" && root.lyricsLines.length > 0
        repeat: true
        onTriggered: {
            if (!root.activePlayer) return;
            let pos = root.activePlayer.position || 0;
            // Some MPRIS players report microseconds if > 100000
            if (pos > 100000) pos = pos / 1000000.0;
            let idx = -1;
            for (let i = 0; i < root.lyricsLines.length; i++) {
                if (root.lyricsLines[i].t <= pos + 0.35) idx = i;
                else break;
            }
            root.activeLyricIndex = idx;
        }
    }

    property real _prevIdle: 0
    property real _prevTotal: 0

    function closeAll() {
        sidebarOpen = false;
        calendarOpen = false;
        wallpaperOpen = false;
    }

    function openSidebar(tab) {
        calendarOpen = false;
        wallpaperOpen = false;
        sidebarTab = tab || "dash";
        sidebarOpen = true;
        if (sidebarTab === "notifs") unreadCount = 0;
        if (sidebarTab === "wifi") scanWifi();
        if (sidebarTab === "bt") refreshBt();
    }

    function toggleSidebar(tab) {
        let target = tab || "dash";
        if (sidebarOpen && sidebarTab === target) {
            sidebarOpen = false;
        } else {
            openSidebar(target);
        }
    }

    function toggleCalendar() {
        let next = !calendarOpen;
        closeAll();
        calendarOpen = next;
    }

    function toggleWallpaper() {
        let next = !wallpaperOpen;
        closeAll();
        wallpaperOpen = next;
        if (next) scanWallpapers();
    }

    // --- Audio & Brightness ---
    function setVolume(pct) {
        let clamped = Math.max(0, Math.min(100, Math.round(pct)));
        volPct = clamped;
        let frac = (clamped / 100.0).toFixed(2);
        volSetProc.command = ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", frac];
        volSetProc.running = true;
    }

    function toggleMute() {
        volMuteProc.running = true;
    }

    function setBrightness(pct) {
        let clamped = Math.max(5, Math.min(100, Math.round(pct)));
        brightPct = clamped;
        brightSetProc.command = ["brightnessctl", "set", clamped + "%"];
        brightSetProc.running = true;
    }

    function runCmd(cmd) {
        actionProc.command = cmd;
        actionProc.running = true;
    }

    // --- Quick Controls (Battery Saver, Eye Care, Airplane, DND, Location, Screenshot) ---
    function toggleEco() {
        let target = ecoMode ? "off" : "on";
        ecoMode = !ecoMode;
        ecoProc.command = ["/home/melancholic/.local/bin/eco-mode", target];
        ecoProc.running = true;
    }

    function toggleEyeCare() {
        eyeCareMode = !eyeCareMode;
        if (eyeCareMode) {
            eyeProc.command = ["bash", "-c", "pkill -x hyprsunset 2>/dev/null || true; hyprsunset -t " + eyeCareTemp + " >/dev/null 2>&1 &"];
        } else {
            eyeProc.command = ["bash", "-c", "pkill -x hyprsunset 2>/dev/null || true"];
        }
        eyeProc.running = true;
    }

    function cycleEyeCareTemp() {
        if (eyeCareTemp === 4500) eyeCareTemp = 3800;
        else if (eyeCareTemp === 3800) eyeCareTemp = 3000;
        else eyeCareTemp = 4500;
        if (eyeCareMode) {
            eyeProc.command = ["bash", "-c", "pkill -x hyprsunset 2>/dev/null || true; hyprsunset -t " + eyeCareTemp + " >/dev/null 2>&1 &"];
            eyeProc.running = true;
        }
    }

    function toggleAirplane() {
        airplaneMode = !airplaneMode;
        if (airplaneMode) {
            airProc.command = ["bash", "-c", "nmcli radio all off 2>/dev/null; bluetoothctl power off 2>/dev/null; rfkill block all 2>/dev/null || true"];
        } else {
            airProc.command = ["bash", "-c", "rfkill unblock all 2>/dev/null; nmcli radio all on 2>/dev/null || true"];
        }
        airProc.running = true;
    }

    function toggleDnd() {
        dndMode = !dndMode;
        if (dndMode) toastNotifs = [];
    }

    function toggleLocation() {
        locationEnabled = !locationEnabled;
        locProc.command = ["gsettings", "set", "org.gnome.system.location", "enabled", locationEnabled ? "true" : "false"];
        locProc.running = true;
    }

    function takeScreenshot() {
        closeAll();
        runCmd(["bash", "-c", "sleep 0.25 && hyprshot -m region"]);
    }

    function toggleKeepAwake() {
        let target = keepAwakeMode ? "off" : "on";
        keepAwakeMode = !keepAwakeMode;
        awakeProc.command = ["/home/melancholic/.local/bin/keep-awake", target];
        awakeProc.running = true;
    }

    function evaluateBatteryAlert() {
        let isCharging = (batStatus === "Charging" || batStatus === "Full");
        let next = "none";
        if (!isCharging && batPct > 0 && batPct <= 20) {
            next = "low";
        } else if (isCharging && batPct >= 80) {
            next = "high";
        }

        if (next !== batAlert || !_batInitDone) {
            let changed = (next !== batAlert);
            _batInitDone = true;
            batAlert = next;
            let soundArg = (dndMode || volMuted || !changed) ? "silent" : "sound";
            batAlertProc.command = ["/home/melancholic/.local/bin/battery-alert", next, soundArg];
            batAlertProc.running = true;

            if (next !== "none") {
                batHudPreview = "none";
                batHudVisible = true;
                batHudAutoHideTimer.restart();
            } else if (batHudPreview === "none") {
                batHudVisible = false;
                batHudAutoHideTimer.stop();
            }
        }
    }

    function dismissBatteryHud() {
        batHudVisible = false;
        batHudAutoHideTimer.stop();
        if (batHudPreview !== "none") {
            batHudPreview = "none";
            batAlertProc.command = ["/home/melancholic/.local/bin/battery-alert", batAlert, "silent"];
            batAlertProc.running = true;
        }
    }

    function previewBatteryAlert(kind) {
        batHudPreview = kind;
        batHudVisible = true;
        batHudAutoHideTimer.restart();
        let soundArg = (dndMode || volMuted) ? "silent" : "sound";
        batAlertProc.command = ["/home/melancholic/.local/bin/battery-alert", kind, soundArg];
        batAlertProc.running = true;
    }

    Process { id: batAlertProc }

    Timer {
        id: batHudAutoHideTimer
        interval: 8000
        repeat: false
        onTriggered: {
            root.batHudVisible = false;
            if (root.batHudPreview !== "none") {
                root.batHudPreview = "none";
                batAlertProc.command = ["/home/melancholic/.local/bin/battery-alert", root.batAlert, "silent"];
                batAlertProc.running = true;
            }
        }
    }

    // Gentle 4-minute reminder if user still hasn't plugged in (low) or unplugged (high)
    Timer {
        interval: 240000
        running: root.batAlert !== "none" && !root.batHudVisible
        repeat: true
        onTriggered: {
            if (root.batAlert !== "none") {
                root.batHudVisible = true;
                batHudAutoHideTimer.restart();
                if (!root.dndMode && !root.volMuted) {
                    batAlertProc.command = ["/home/melancholic/.local/bin/battery-alert", root.batAlert, "sound"];
                    batAlertProc.running = true;
                }
            }
        }
    }

    Process { id: awakeProc }
    Process {
        id: awakeInitProc
        command: ["/home/melancholic/.local/bin/keep-awake", "status"]
        stdout: SplitParser {
            onRead: d => {
                root.keepAwakeMode = (d.trim() === "on");
            }
        }
    }

    Process {
        id: ecoProc
        onExited: statsProc.running = true
    }
    Process { id: eyeProc }
    Process {
        id: airProc
        onExited: statsProc.running = true
    }
    Process { id: locProc }

    // --- Inline Wi-Fi Controls ---
    function toggleWifi() {
        let next = wifiEnabled ? "off" : "on";
        wifiStatusMsg = next === "on" ? "Enabling Wi-Fi..." : "Disabling Wi-Fi...";
        wifiActionProc.command = ["nmcli", "radio", "wifi", next];
        wifiActionProc.running = true;
    }

    function scanWifi() {
        if (wifiScanProc.running) return;
        wifiScanning = true;
        _wifiScanBuf = [];
        _savedWifiSet = {};
        wifiScanProc.running = true;
    }

    function connectWifi(ssid, password) {
        wifiStatusMsg = "Connecting to " + ssid + "...";
        if (password && password.length > 0) {
            wifiActionProc.command = ["nmcli", "dev", "wifi", "connect", ssid, "password", password];
        } else {
            wifiActionProc.command = ["nmcli", "dev", "wifi", "connect", ssid];
        }
        wifiActionProc.running = true;
    }

    function disconnectWifi() {
        wifiStatusMsg = "Disconnecting...";
        wifiActionProc.command = ["bash", "-c", "DEV=$(nmcli -t -f DEVICE,TYPE dev | awk -F: '$2==\"wifi\"{print $1; exit}'); nmcli dev disconnect \"$DEV\""];
        wifiActionProc.running = true;
    }

    function forgetWifi(ssid) {
        wifiStatusMsg = "Forgetting " + ssid + "...";
        wifiActionProc.command = ["nmcli", "connection", "delete", ssid];
        wifiActionProc.running = true;
    }

    // --- Inline Bluetooth Controls ---
    function toggleBluetooth() {
        let next = btEnabled ? "off" : "on";
        btStatusMsg = next === "on" ? "Powering on..." : "Powering off...";
        btActionProc.command = ["bluetoothctl", "power", next];
        btActionProc.running = true;
    }

    function refreshBt() {
        if (btListProc.running) return;
        _btScanBuf = [];
        btListProc.running = true;
    }

    function scanBt() {
        if (btScanProc.running) return;
        btScanning = true;
        btStatusMsg = "Scanning nearby devices (6s)...";
        btScanProc.running = true;
    }

    function connectBt(mac, name) {
        btStatusMsg = "Connecting to " + name + "...";
        btActionProc.command = [
            "bash", "-c",
            "bluetoothctl trust \"" + mac + "\" >/dev/null 2>&1; " +
            "bluetoothctl pair \"" + mac + "\" >/dev/null 2>&1; " +
            "bluetoothctl connect \"" + mac + "\""
        ];
        btActionProc.running = true;
    }

    function disconnectBt(mac, name) {
        btStatusMsg = "Disconnecting " + name + "...";
        btActionProc.command = ["bluetoothctl", "disconnect", mac];
        btActionProc.running = true;
    }

    // --- Wallpapers ---
    function scanWallpapers() {
        if (wpScanProc.running) return;
        _wpScanBuf = [];
        wpScanProc.running = true;
    }

    function applyWallpaper(path) {
        activeWallpaper = path;
        wpApplyProc.command = ["/home/melancholic/.local/bin/apply-wallpaper-theme", path];
        wpApplyProc.running = true;
    }

    function loadColors() {
        if (colorReadProc.running) return;
        colorReadProc.buf = "";
        colorReadProc.running = true;
    }

    Component.onCompleted: {
        loadColors();
        awakeInitProc.running = true;
        recProc.command = ["/home/melancholic/.local/bin/gsr-control", "status"];
        recProc.running = true;
        webcamRefresh();
    }

    Process {
        id: colorReadProc
        property string buf: ""
        command: ["cat", "/home/melancholic/.config/quickshell/colors.json"]
        stdout: SplitParser {
            splitMarker: ""
            onRead: d => { colorReadProc.buf += d; }
        }
        onExited: (code, status) => {
            if (code === 0 && colorReadProc.buf.trim().length > 0) {
                try {
                    Theme.applyColors(JSON.parse(colorReadProc.buf));
                } catch (e) {}
            }
            colorReadProc.buf = "";
        }
    }

    // --- Notifications ---
    function dismissNotif(nid) {
        notifications = notifications.filter(n => n.uid !== nid);
        toastNotifs = toastNotifs.filter(n => n.uid !== nid);
    }

    function dismissToast(nid) {
        toastNotifs = toastNotifs.filter(n => n.uid !== nid);
    }

    function clearAllNotifs() {
        notifications = [];
        toastNotifs = [];
        unreadCount = 0;
    }

    NotificationServer {
        id: notifServer
        keepOnReload: true
        bodySupported: true
        actionsSupported: true

        onNotification: notif => {
            notif.tracked = true;
            let now = new Date();
            let ts = String(now.getHours()).padStart(2, "0") + ":" + String(now.getMinutes()).padStart(2, "0");
            let uid = root._notifSeq++;
            let entry = {
                uid: uid,
                appName: notif.appName || "System",
                summary: notif.summary || "Notification",
                body: notif.body || "",
                time: ts
            };
            let list = root.notifications.slice();
            list.unshift(entry);
            if (list.length > 40) list = list.slice(0, 40);
            root.notifications = list;

            if (!(root.sidebarOpen && root.sidebarTab === "notifs")) {
                root.unreadCount += 1;
            }

            if (!root.dndMode) {
                let toasts = root.toastNotifs.slice();
                toasts.unshift(entry);
                if (toasts.length > 3) toasts = toasts.slice(0, 3);
                root.toastNotifs = toasts;
            }
        }
    }

    // Auto-expire toasts every 5 seconds
    Timer {
        interval: 5000
        running: root.toastNotifs.length > 0
        repeat: true
        onTriggered: {
            if (root.toastNotifs.length > 0) {
                let copy = root.toastNotifs.slice(0, root.toastNotifs.length - 1);
                root.toastNotifs = copy;
            }
        }
    }

    // Live PipeWire Audio Spectrum Process (runs ONLY while music is playing AND NOT in ECO mode!)
    Process {
        id: spectrumProc
        running: root.isMusicPlaying && !root.ecoMode
        command: ["/home/melancholic/.local/bin/audio-spectrum"]
        stdout: SplitParser {
            onRead: data => {
                let parts = data.trim().split(/\s+/);
                if (parts.length >= 16) {
                    let arr = [];
                    for (let i = 0; i < 16; i++) {
                        arr.push(parseFloat(parts[i]) || 0.05);
                    }
                    root.audioBars = arr;
                }
            }
        }
    }

    Process { id: volSetProc }
    Process {
        id: volMuteProc
        command: ["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]
        onExited: statsProc.running = true
    }
    Process { id: brightSetProc }
    Process { id: actionProc }
    Process { id: wpApplyProc }

    Process {
        id: wifiActionProc
        property string lastErr: ""
        stderr: SplitParser { onRead: d => { wifiActionProc.lastErr = d.trim(); } }
        stdout: SplitParser { onRead: d => { if (d.trim().length > 0) root.wifiStatusMsg = d.trim(); } }
        onExited: (code, status) => {
            if (code !== 0 && wifiActionProc.lastErr.length > 0) {
                root.wifiStatusMsg = "Error: " + wifiActionProc.lastErr;
            } else if (code === 0) {
                root.wifiStatusMsg = "Connected";
            }
            wifiActionProc.lastErr = "";
            statsProc.running = true;
            scanWifi();
        }
    }

    Process {
        id: wifiScanProc
        command: [
            "bash", "-c",
            "nmcli -t -f NAME,TYPE connection show 2>/dev/null | awk -F: '$2==\"802-11-wireless\"{print \"SAVED:\"$1}'; " +
            "nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY dev wifi list --rescan auto 2>/dev/null | while IFS=: read -r inuse ssid sig sec; do " +
            "  [ -z \"$ssid\" ] && continue; " +
            "  echo \"NET:$inuse:$ssid:$sig:$sec\"; " +
            "done"
        ]
        stdout: SplitParser {
            onRead: data => {
                let line = data.trim();
                if (line.startsWith("SAVED:")) {
                    root._savedWifiSet[line.substring(6)] = true;
                } else if (line.startsWith("NET:")) {
                    let p = line.substring(4).split(":");
                    if (p.length >= 4) {
                        let inUse = (p[0] === "*");
                        let ssid = p[1];
                        let sig = parseInt(p[2]) || 0;
                        let sec = p.slice(3).join(":") || "";
                        // Deduplicate by SSID keeping strongest signal
                        let found = false;
                        for (let i = 0; i < root._wifiScanBuf.length; i++) {
                            if (root._wifiScanBuf[i].ssid === ssid) {
                                if (inUse || sig > root._wifiScanBuf[i].signal) {
                                    root._wifiScanBuf[i] = {
                                        ssid: ssid,
                                        signal: sig,
                                        security: sec,
                                        inUse: inUse || root._wifiScanBuf[i].inUse,
                                        saved: !!root._savedWifiSet[ssid]
                                    };
                                }
                                found = true;
                                break;
                            }
                        }
                        if (!found) {
                            root._wifiScanBuf.push({
                                ssid: ssid,
                                signal: sig,
                                security: sec,
                                inUse: inUse,
                                saved: !!root._savedWifiSet[ssid]
                            });
                        }
                    }
                }
            }
        }
        onExited: {
            let list = root._wifiScanBuf.slice();
            list.sort((a, b) => {
                if (a.inUse !== b.inUse) return a.inUse ? -1 : 1;
                return b.signal - a.signal;
            });
            root.wifiNetworks = list;
            root.wifiScanning = false;
        }
    }

    Process {
        id: btActionProc
        property string lastOut: ""
        stdout: SplitParser { onRead: d => { btActionProc.lastOut = d.trim(); } }
        stderr: SplitParser { onRead: d => { btActionProc.lastOut = d.trim(); } }
        onExited: (code, status) => {
            root.btStatusMsg = code === 0 ? "Done" : (btActionProc.lastOut || "Action failed");
            btActionProc.lastOut = "";
            statsProc.running = true;
            refreshBt();
        }
    }

    Process {
        id: btScanProc
        command: ["bash", "-c", "bluetoothctl --timeout 6 scan on >/dev/null 2>&1 || true"]
        onExited: {
            root.btScanning = false;
            root.btStatusMsg = "Scan complete";
            refreshBt();
        }
    }

    Process {
        id: btListProc
        command: [
            "bash", "-c",
            "bluetoothctl devices 2>/dev/null | while read -r _ mac name; do " +
            "  [ -z \"$mac\" ] && continue; " +
            "  info=$(bluetoothctl info \"$mac\" 2>/dev/null); " +
            "  conn=$(echo \"$info\" | awk '/Connected:/{print $2; exit}'); " +
            "  pair=$(echo \"$info\" | awk '/Paired:/{print $2; exit}'); " +
            "  echo \"DEV|$mac|$name|${conn:-no}|${pair:-no}\"; " +
            "done"
        ]
        stdout: SplitParser {
            onRead: data => {
                let line = data.trim();
                if (line.startsWith("DEV|")) {
                    let p = line.split("|");
                    if (p.length >= 5) {
                        root._btScanBuf.push({
                            mac: p[1],
                            name: p[2] || p[1],
                            connected: p[3] === "yes",
                            paired: p[4] === "yes"
                        });
                    }
                }
            }
        }
        onExited: {
            let list = root._btScanBuf.slice();
            list.sort((a, b) => {
                if (a.connected !== b.connected) return a.connected ? -1 : 1;
                if (a.paired !== b.paired) return a.paired ? -1 : 1;
                return a.name.localeCompare(b.name);
            });
            root.btDevices = list;
        }
    }

    Process {
        id: wpScanProc
        command: [
            "bash", "-c",
            "find \"$HOME/Downloads/wallpapers\" \"$HOME/Pictures/wallpapers\" \"$HOME/Pictures\" -maxdepth 2 -type f " +
            "\\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) 2>/dev/null | grep -v '_hyprshot' | sort -u"
        ]
        stdout: SplitParser {
            onRead: data => {
                let p = data.trim();
                if (p.length > 0) root._wpScanBuf.push(p);
            }
        }
        onExited: {
            root.wallpapers = root._wpScanBuf.slice();
        }
    }

    // Fast 1s clock timer
    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            let now = new Date();
            let hh = String(now.getHours()).padStart(2, "0");
            let mm = String(now.getMinutes()).padStart(2, "0");
            let ss = String(now.getSeconds()).padStart(2, "0");
            root.timeStr = hh + ":" + mm + ":" + ss;

            let dd = String(now.getDate()).padStart(2, "0");
            let mo = String(now.getMonth() + 1).padStart(2, "0");
            let yyyy = now.getFullYear();
            let days = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];
            root.dateStr = dd + "." + mo + "." + yyyy + ", " + days[now.getDay()];
        }
    }

    // System stats poll (2.5s normal, 10s in ECO mode to minimize wakeups!)
    Timer {
        id: statsTimer
        interval: root.ecoMode ? 10000 : 2500
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!statsProc.running) statsProc.running = true;
        }
    }

    Process {
        id: statsProc
        command: [
            "bash", "-c",
            "echo \"USER:$(whoami)\"; " +
            "echo \"UP:$(uptime -p | sed 's/^up //')\"; " +
            "awk '/^cpu / {print \"CPU:\"$2\" \"$3\" \"$4\" \"$5\" \"$6\" \"$7\" \"$8}' /proc/stat; " +
            "free -m | awk '/Mem:/ {printf \"RAM:%d:%d:%d\\n\", ($3*100)/$2, $3, $2}'; " +
            "df -P / | awk 'NR==2 {gsub(/%/,\"\",$5); print \"DISK:\"$5}'; " +
            "BAT=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -n1); " +
            "if [ -n \"$BAT\" ]; then " +
            "  W=\"\"; " +
            "  if [ -f \"$BAT/current_now\" ] && [ -f \"$BAT/voltage_now\" ]; then " +
            "    W=$(awk -v c=\"$(cat $BAT/current_now)\" -v v=\"$(cat $BAT/voltage_now)\" 'BEGIN{printf \"%.1fW\", (c*v)/1000000000000}'); " +
            "  fi; " +
            "  echo \"BAT:$(cat $BAT/capacity):$(cat $BAT/status):$W\"; " +
            "else echo \"BAT:100:AC:\"; fi; " +
            "echo \"ECO:$(/home/melancholic/.local/bin/eco-mode status 2>/dev/null || echo OFF)\"; " +
            "pgrep -x hyprsunset >/dev/null 2>&1 && echo \"EYE:ON\" || echo \"EYE:OFF\"; " +
            "LOC=$(gsettings get org.gnome.system.location enabled 2>/dev/null || echo false); echo \"LOC:$LOC\"; " +
            "VOL=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null); echo \"VOL:$VOL\"; " +
            "BRI=$(brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d '%'); echo \"BRI:${BRI:-70}\"; " +
            "WRAD=$(nmcli radio wifi 2>/dev/null || echo disabled); " +
            "WLINE=$(nmcli -t -f ACTIVE,SSID,SIGNAL dev wifi 2>/dev/null | awk -F: '$1==\"yes\" {print $2\":\"$3; exit}'); " +
            "if [ -z \"$WLINE\" ]; then " +
            "  ETH=$(nmcli -t -f TYPE,STATE dev 2>/dev/null | awk -F: '$1==\"ethernet\" && $2==\"connected\" {print \"Ethernet:100\"; exit}'); " +
            "  WLINE=${ETH:-Offline:0}; " +
            "fi; " +
            "echo \"WIFI:$WRAD:$WLINE\"; " +
            "BTPWR=$(bluetoothctl show 2>/dev/null | awk '/Powered:/ {print $2; exit}'); " +
            "BTDEV=$(bluetoothctl devices Connected 2>/dev/null | head -n1 | cut -d' ' -f3-); " +
            "echo \"BT:${BTPWR:-no}:${BTDEV}\"; " +
            "for h in /sys/class/hwmon/hwmon*; do " +
            "  if [ \"$(cat $h/name 2>/dev/null)\" = \"coretemp\" ]; then " +
            "    for f in $h/temp*_input; do " +
            "      lbl=$(cat ${f%_input}_label 2>/dev/null || basename $f); " +
            "      val=$(cat $f 2>/dev/null); " +
            "      echo \"TEMP:$lbl:$((val/1000))\"; " +
            "    done; " +
            "  fi; " +
            "done"
        ]

        stdout: SplitParser {
            onRead: data => {
                let line = data.trim();
                if (line.startsWith("USER:")) {
                    root.userName = line.substring(5);
                } else if (line.startsWith("UP:")) {
                    root.uptimeStr = "up " + line.substring(3);
                } else if (line.startsWith("CPU:")) {
                    let parts = line.substring(4).trim().split(/\s+/).map(Number);
                    if (parts.length >= 4) {
                        let idle = parts[3] + (parts[4] || 0);
                        let total = parts.reduce((a, b) => a + b, 0);
                        if (root._prevTotal > 0 && total > root._prevTotal) {
                            let dIdle = idle - root._prevIdle;
                            let dTotal = total - root._prevTotal;
                            root.cpuPct = Math.max(0, Math.min(100, Math.round((1 - dIdle / dTotal) * 100)));
                        }
                        root._prevIdle = idle;
                        root._prevTotal = total;
                    }
                } else if (line.startsWith("RAM:")) {
                    let p = line.substring(4).split(":");
                    root.ramPct = parseInt(p[0]) || 0;
                    let usedG = ((parseInt(p[1]) || 0) / 1024.0).toFixed(1);
                    let totG = ((parseInt(p[2]) || 0) / 1024.0).toFixed(1);
                    root.ramText = usedG + "/" + totG + "G";
                } else if (line.startsWith("DISK:")) {
                    root.diskPct = parseInt(line.substring(5)) || 0;
                } else if (line.startsWith("BAT:")) {
                    let p = line.substring(4).split(":");
                    root.batPct = parseInt(p[0]) || 0;
                    root.batStatus = p[1] || "Unknown";
                    root.batWatts = p[2] || "";
                    root.evaluateBatteryAlert();
                } else if (line.startsWith("ECO:")) {
                    root.ecoMode = (line.substring(4) === "ON");
                } else if (line.startsWith("EYE:")) {
                    root.eyeCareMode = (line.substring(4) === "ON");
                } else if (line.startsWith("LOC:")) {
                    root.locationEnabled = (line.substring(4) === "true");
                } else if (line.startsWith("VOL:")) {
                    let txt = line.substring(4);
                    root.volMuted = txt.indexOf("MUTED") !== -1;
                    let m = txt.match(/([0-9]+\.[0-9]+)/);
                    if (m) root.volPct = Math.round(parseFloat(m[1]) * 100);
                } else if (line.startsWith("BRI:")) {
                    root.brightPct = parseInt(line.substring(4)) || 70;
                } else if (line.startsWith("WIFI:")) {
                    let p = line.substring(5).split(":");
                    root.wifiEnabled = (p[0] === "enabled");
                    let ssid = p[1] || "Offline";
                    root.wifiSsid = (ssid === "--") ? "Wi-Fi" : ssid;
                    root.wifiSignal = parseInt(p[2]) || 0;
                    root.airplaneMode = !root.wifiEnabled && !root.btEnabled;
                } else if (line.startsWith("BT:")) {
                    let rest = line.substring(3);
                    let idx = rest.indexOf(":");
                    if (idx !== -1) {
                        root.btEnabled = (rest.substring(0, idx) === "yes");
                        root.btDevice = rest.substring(idx + 1).trim();
                        root.airplaneMode = !root.wifiEnabled && !root.btEnabled;
                    }
                } else if (line.startsWith("TEMP:")) {
                    let p = line.substring(5).split(":");
                    let lbl = p[0];
                    let val = parseInt(p[1]) || 0;
                    if (lbl.indexOf("Package") !== -1) {
                        root.pkgTemp = val;
                        let hist = root.tempHistory.slice(1);
                        hist.push(val);
                        root.tempHistory = hist;
                    } else if (lbl.indexOf("Core") !== -1) {
                        let arr = root.coreTemps.slice();
                        let found = false;
                        for (let i = 0; i < arr.length; i++) {
                            if (arr[i].label === lbl) {
                                arr[i] = { label: lbl, temp: val };
                                found = true;
                                break;
                            }
                        }
                        if (!found && arr.length < 6) {
                            arr.push({ label: lbl, temp: val });
                        }
                        root.coreTemps = arr;
                    }
                }
            }
        }
    }
}

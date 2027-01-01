pragma Singleton
import QtQuick

// Dynamic Wallpaper-Reactive Cyberpunk + Nothing Phone OS Palette
QtObject {
    property color bg: "#e80b0d14"
    property color bgSolid: "#0b0d14"
    property color barBg: "#dd090b10"
    property color cardBg: "#eb11141e"
    property color surface: "#1a1e2c"
    property color surfaceHover: "#252b3f"
    property color border: "#6600f0ff"
    property color borderDim: "#262c3f"

    property color accent: "#00f0ff"
    property color cyan: "#00f0ff"
    property color nothingRed: "#ff2a55"
    property color green: "#9ece6a"
    property color yellow: "#f5b041"
    property color red: "#ff2a55"
    property color purple: "#c084fc"

    property color fg: "#eef2ff"
    property color fgDim: "#8b93b0"
    property color fgMuted: "#4b526d"

    readonly property string font: "Geist Pixel"
    readonly property string fontDot: "NDOT 47 (inspired by NOTHING)"
    readonly property string fontIcon: "JetBrainsMono Nerd Font"

    function applyColors(c) {
        if (!c) return;
        if (c.bg) bg = c.bg;
        if (c.bgSolid) bgSolid = c.bgSolid;
        if (c.barBg) barBg = c.barBg;
        if (c.cardBg) cardBg = c.cardBg;
        if (c.surface) surface = c.surface;
        if (c.surfaceHover) surfaceHover = c.surfaceHover;
        if (c.border) border = c.border;
        if (c.borderDim) borderDim = c.borderDim;
        if (c.accent) accent = c.accent;
        if (c.cyan) cyan = c.cyan;
        if (c.nothingRed) nothingRed = c.nothingRed;
        if (c.red) red = c.red;
        if (c.purple) purple = c.purple;
        if (c.green) green = c.green;
        if (c.yellow) yellow = c.yellow;
        if (c.fg) fg = c.fg;
        if (c.fgDim) fgDim = c.fgDim;
        if (c.fgMuted) fgMuted = c.fgMuted;
    }
}

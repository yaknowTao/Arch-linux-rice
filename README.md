# ⋮⋮ ARCH // HYPRLAND RICE — Cyberpunk + Nothing OS Dotfiles

> **A complete, living Arch Linux + Hyprland 0.57 (Lua) + Quickshell desktop workstation** — featuring a real-time wallpaper color-extraction engine, custom Qt6/QML TopBar & Sidebar, live Spotify lyrics + 16-bar audio spectrum, Nothing OS typewriter lockscreen, 20%/80% battery health reflexes, frosted-glass LazyVim Neovim, and a built-in YouTube/creator recording studio.

---

## 📖 Included Book: *The `.config`* (`docs/The_.config.pdf` — 306 Pages)

Inside [`docs/The_.config.pdf`](docs/The_.config.pdf) is a complete **306-page technical book** titled ***The `.config`*** that documents every single modification, file, daemon, shader, and script in this repository.

### Why "Feynman" in the Commit & Book?
You'll notice references to **Richard Feynman** in the commit history and inside the book. That's because the entire guide is written using the **Feynman Technique** — Nobel physicist Richard Feynman's famous method of explaining complex systems in plain, intuitive, first-principles language without hiding behind jargon. Instead of dumping cryptic dotfiles with *"just paste this and pray"*, the book opens the hood on every single mechanism so anyone can genuinely understand how their Linux desktop works.

### What's Inside `docs/The_.config.pdf`
* **Part I — Foundations & The Hyprland Compositor (Ch. 1–3):** What `~/.config` really is (XDG Base Directory Spec), why Linux desktops work as cooperating specialists over files/Wayland/IPC sockets, Hyprland 0.57 modular Lua, damped spring physics (`ζ ≈ 0.9374`), frosted-glass Dual-Kawase blur, Eco Mode direct-scanout physics, battery border overrides, keybinds, and window rules.
* **Part II — The Chameleon Wallpaper & Color Engine (Ch. 4–5):** The math inside `apply-wallpaper-theme` — why RGB averaging makes muddy brown, how `ffmpeg` downsamples a 4K image to 96×54 raw bytes, vectorized NumPy RGB→HSV projection, 24-bin weighted hue histograms ($S^{1.6} \times V^{0.8}$), 60° secondary contrast selection, obsidian glass surface clamping, and the 300ms 1-to-7 live broadcast across the entire desktop.
* **Part III — Quickshell: Building a Reactive Desktop Shell (Ch. 6–8):** Wayland `wlr-layer-shell`, QML reactive bindings, `Theme.qml` singleton hot-reloading, `shell.qml` IPC, a complete tour of the 1,113-line `SysState.qml` telemetry/MPRIS/recorder engine, and all 6 UI surfaces (`TopBar.qml`, the 2,247-line `Sidebar.qml`, `WallpaperSwitcher.qml`, `CalendarPopup.qml`, `NotificationToasts.qml`, and `BatteryGlyphHUD.qml`).
* **Part IV — Lockscreen, Power & Silent Daemons (Ch. 9–10):** `hyprlock.conf` Kawase blur + film grain + clock-driven typewriter timing, `hypridle`, `hyprsunset`, `eco-mode`, lithium-ion 20%–80% chemistry in `battery-alert`, `keep-awake`, PipeWire FFT frequency buckets in `audio-spectrum`, and synced LRC parsing in `fetch-lyrics`.
* **Part V — Terminal, Launcher, Neovim & Toolkit Cohesion (Ch. 11–13):** Alacritty (`Geist Pixel` + `inotify` live color reload), Starship, Fastfetch, Rofi, Peaclock, `anime-gif`, LazyVim Neovim (`tokyonight.nvim` glass transparency, `intellisense.lua`, `snacks.nvim`), 2×4 Unicode Braille art math (`U+2800–U+28FF`), and GTK3/GTK4/Qt6/Spicetify cohesion.
* **Part VI — The Creator Studio & Dotfiles Playbook (Ch. 14–16):** Zero-copy DMA-BUF GPU recording (`gsr-control`, CFR vs VFR, Unix signals `SIGUSR2`/`SIGINT`), USB 2.0 `MJPG` vs `YUYV` webcam bandwidth math (`webcam-pip`), native Wayland PyQt6 `sticky-notes` (`fcntl.flock` atomic saves + Hyprland Lua `hl.dsp.window.pin()`), WirePlumber USB mic auto-priority, Kdenlive `KXmlGui` shortcuts, GNU Stow, Master Keybind Atlas, and Troubleshooting First-Aid.
* **Part VII — Complete Annotated Source Archive (Appendices A–D):** Verbatim, line-numbered listings of all **66 authored config files and helper scripts** (inspired by John Lions' *Commentary on UNIX*), making the PDF both a textbook and an offline reference manual.

---

## 🏗️ System Architecture

Nothing in this desktop is a black box or monolith. Small, focused Linux tools communicate through **plain-text state files**, **Wayland layer-shell surfaces**, **Unix IPC sockets**, and **PipeWire/D-Bus**:

```mermaid
flowchart TD
    WP["Wallpaper Switcher (SUPER + B)"] --> AWT["apply-wallpaper-theme<br/>(ffmpeg + NumPy HSV Math)"]
    AWT -->|"grow transition"| AWWW["awww-daemon"]
    AWT -->|"colors.json + qs ipc"| QS["Quickshell (Qt6 / QML)<br/>SysState + Theme"]
    AWT -->|"theme_colors.lua + hyprctl reload"| HL["Hyprland 0.57 (Lua)<br/>Compositor • Blur • Springs • Binds"]
    AWT -->|"colors.toml (inotify)"| ALA["Alacritty + LazyVim Neovim"]
    AWT -->|"colors.rasi / hyprlock-colors.conf"| ROFI["Rofi + Hyprlock + Peaclock"]

    HL <-->|"qs ipc call rice ..."| QS
    QS --> TOP["TopBar • Sidebar • Calendar<br/>Toasts • BatteryGlyphHUD"]
    QS --> DAEMONS["Helper Scripts (~/.local/bin)<br/>gsr-control • eco-mode • battery-alert<br/>keep-awake • audio-spectrum • fetch-lyrics"]
    HL --> CREATOR["Creator Tools (~/.config/hypr/scripts)<br/>webcam-pip (mpv/V4L2) • sticky-notes (PyQt6)"]
    DAEMONS -->|"eco_state.lua / battery_alert_state.lua"| HL
    PW["PipeWire + WirePlumber<br/>(51-usb-mic-priority.conf)"] --> DAEMONS
```

### Repository Structure
```text
.
├── config/                    # Copies into ~/.config/
│   ├── hypr/                  # Hyprland 0.57 Lua modules, hyprlock, hypridle, webcam-pip, sticky-notes
│   ├── quickshell/            # Custom TopBar, Sidebar, WallpaperSwitcher, Calendar, Toasts, HUD
│   ├── alacritty/             # Frosted-glass GPU terminal (Geist Pixel + live colors.toml)
│   ├── rofi/                  # Rounded glass app & command launcher
│   ├── nvim/                  # LazyVim + transparent Tokyo Night + Braille dashboard
│   ├── fastfetch/             # Custom Arch hardware telemetry
│   ├── peaclock/              # Translucent floating terminal clock & timer
│   ├── wireplumber/           # Automatic USB wireless mic input priority
│   ├── starship.toml          # Minimal shell prompt
│   └── kdenliveui.rc          # Fast creator shortcuts for Kdenlive (~/.local/share/kxmlgui5/kdenlive/)
├── local-bin/                 # Copies into ~/.local/bin/ (chmod +x)
└── docs/
    └── The_.config.pdf        # 306-page Feynman-style architecture & annotated source book
```

---

## 🚀 Complete Guide: How to Apply This Entire `.config` on Your System

> **Target OS:** Arch Linux (or Arch-based distros like EndeavourOS / CachyOS) running **Hyprland 0.57+ (Lua config)**.
> ⚠️ **Always back up your existing `~/.config` first!**

### Step 1: Back Up Your Current Setup
```bash
cp -r ~/.config ~/.config-backup-$(date +%Y%m%d)
```

### Step 2: Install Dependencies (Arch + AUR)
Install the core packages with `pacman`:
```bash
sudo pacman -S --needed \
  hyprland hyprlock hypridle hyprsunset \
  alacritty rofi-wayland fastfetch starship neovim \
  mpv ffmpeg python python-numpy python-pyqt6 \
  pipewire pipewire-pulse wireplumber playerctl brightnessctl \
  wl-clipboard cliphist network-manager-applet libnotify v4l-utils \
  ttf-jetbrains-mono-nerd noto-fonts-cjk
```
Install the AUR packages (using `yay` or `paru`):
```bash
yay -S --needed quickshell awww hyprshot gpu-screen-recorder peaclock
```
*(Fonts used by the lockscreen & UI: install **`Geist Pixel`**, **`NDOT 47 (inspired by NOTHING)`**, and **`Dela Gothic One`** into `~/.local/share/fonts/` and run `fc-cache -fv`.)*

### Step 3: Clone & Copy Configs + Scripts
```bash
git clone https://github.com/yaknowTao/Arch-linux-rice.git ~/Arch-linux-rice
cd ~/Arch-linux-rice

# Copy desktop configs into ~/.config
cp -r config/{hypr,quickshell,alacritty,rofi,fastfetch,nvim,peaclock,wireplumber} ~/.config/
cp config/starship.toml ~/.config/

# (Optional) Kdenlive creator shortcuts
mkdir -p ~/.local/share/kxmlgui5/kdenlive
cp config/kdenliveui.rc ~/.local/share/kxmlgui5/kdenlive/

# Copy helper scripts into ~/.local/bin and make executable
mkdir -p ~/.local/bin
cp local-bin/* ~/.local/bin/
chmod +x ~/.local/bin/* ~/.config/hypr/scripts/*
```

### Step 4: Replace Hardcoded `/home/melancholic` Paths With Your Username
A few scripts and QML files reference `/home/melancholic`. Update them cleanly to your own `$HOME` in one command:
```bash
grep -rl "/home/melancholic" ~/.config/hypr ~/.config/quickshell ~/.local/bin 2>/dev/null \
  | xargs -r sed -i "s|/home/melancholic|$HOME|g"
```

### Step 5: Set Up Wallpapers, Quickshell Service & Audio
1. **Add wallpapers** into `~/Downloads/wallpapers/` (`.jpg` / `.png` / `.webp`), then run the color engine once to initialize all theme files:
   ```bash
   ~/.local/bin/apply-wallpaper-theme ~/Downloads/wallpapers/<your-wallpaper>.jpg
   ```
2. **Create & enable the Quickshell systemd user service** (`~/.config/systemd/user/quickshell-rice.service`):
   ```ini
   [Unit]
   Description=Quickshell Custom Rice
   After=graphical-session.target

   [Service]
   ExecStart=/usr/bin/quickshell -p %h/.config/quickshell
   Restart=on-failure
   RestartSec=1

   [Install]
   WantedBy=default.target
   ```
   Then enable & start it + restart WirePlumber + reload Hyprland:
   ```bash
   systemctl --user daemon-reload
   systemctl --user enable --now quickshell-rice.service
   systemctl --user restart wireplumber
   hyprctl reload
   ```

---

## ⌨️ Keybind Quick Reference

| Shortcut | Action |
| :--- | :--- |
| `SUPER + Q` | Open **Alacritty** terminal |
| `SUPER + Space` | Open **Rofi** app/command launcher |
| `SUPER + D` | Toggle **Quickshell Sidebar** (Dashboard / Recorder / Wi-Fi / BT / Lyrics) |
| `SUPER + B` | Open **Wallpaper Switcher** (triggers live 7-app color sync) |
| `SUPER + N` | Toggle **Calendar Popup** |
| `SUPER + SHIFT + C` | Toggle **Floating Webcam PiP** (pinned across all workspaces) |
| `SUPER + SHIFT + N` | Spawn a new **Floating Multi-Color Sticky Note** |
| `SUPER + ALT + N` | Restore all saved **Sticky Notes** |
| `SUPER + E` | Open File Manager (`dolphin`) |
| `SUPER + C` / `SUPER + V` | Close active window / Toggle floating |
| `SUPER + 1..0` | Switch workspaces (`SUPER + SHIFT + 1..0` moves window) |
| `SUPER + LMB / RMB` | Drag / Resize any window |
| `Print` | Region screenshot (`hyprshot -m region`) |
| **Kdenlive:** `Ctrl+B` / `Ctrl+Shift+B` | Cut clip / Cut all tracks at playhead |
| **Kdenlive:** `Ctrl+I` / `Ctrl+T` / `Shift+Del` | Import media / Add text / Ripple delete |

---

## 💡 Transparency & Credits
This entire rice was built iteratively on Arch Linux with AI assistance (Antigravity) and documented from first principles in [`docs/The_.config.pdf`](docs/The_.config.pdf) so anyone can learn from it, customize it, or tear it apart—**no paywalled tutorials required.**

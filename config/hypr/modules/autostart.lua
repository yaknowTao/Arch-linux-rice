-------------------
---- AUTOSTART ----
-------------------

-- See https://wiki.hypr.land/Configuring/Basics/Autostart/

-- Autostart necessary processes (like notifications daemons, status bars, etc.)
-- Or execute your favorite apps at launch like this:
hl.on("hyprland.start", function ()
  hl.exec_cmd("awww-daemon")
  hl.exec_cmd("nm-applet")
  hl.exec_cmd("hyprctl setcursor blade-runner-joi 88")
  hl.exec_cmd("systemctl --user start quickshell-rice.service")
  hl.exec_cmd("bash -c \"pgrep -u $USER -x wl-paste >/dev/null || wl-paste --watch cliphist store &\"")
  hl.exec_cmd("hyprpaper & hypridle")
end)
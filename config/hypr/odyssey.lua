-- Managed by Odyssey host integration v3
hl.on("hyprland.start", function()
    hl.exec_cmd("systemctl --user start odyssey.service")
    hl.exec_cmd("bash -c \"pgrep -u $USER -x wl-paste >/dev/null || wl-paste --watch cliphist store &\"")
end)

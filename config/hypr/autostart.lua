-- Autostart necessary processes (like notifications daemons, status bars, etc.)

hl.on("hyprland.start", function()
    hl.exec_cmd("QS_THEME=\"$(cat \"$HOME/.cache/theme-switch/current_theme\" 2>/dev/null)\" qs")
    hl.exec_cmd("awww-daemon & swaync")
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP GDK_BACKEND")
    hl.exec_cmd("fcitx5 -d")
    hl.exec_cmd("xsettingsd")
end)


-- Autostart necessary processes (like notifications daemons, status bars, etc.)

hl.on("hyprland.start", function()
    hl.exec_cmd("waybar & awww-daemon & swaync")
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP GDK_BACKEND")
    hl.exec_cmd("fcitx5 -d")
end)


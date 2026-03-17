#!/bin/bash

# Get the current window's properties
window_info=$(hyprctl activewindow -j)
window_class=$(echo "$window_info" | jq -r ".class")
is_floating=$(echo "$window_info" | jq -r ".floating")

# Toggle the floating state
hyprctl dispatch togglefloating

# ONLY resize if the window was previously TILED (false) 
# and is the correct class.
if [[ "$is_floating" == "false" ]] && [[ "$window_class" == "Alacritty" || "$window_class" == "terminal-float" ]]; then
    hyprctl dispatch resizeactive exact 70% 70%
    hyprctl dispatch centerwindow
fi

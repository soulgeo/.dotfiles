#!/bin/bash

# 1. Get the current window's properties
window_info=$(hyprctl activewindow -j)
window_class=$(echo "$window_info" | jq -r ".class")
is_floating=$(echo "$window_info" | jq -r ".floating")

# 2. Get the focused monitor's dimensions
monitor_info=$(hyprctl monitors -j)
m_width=$(echo "$monitor_info" | jq -r '.[] | select(.focused==true) | .width')
m_height=$(echo "$monitor_info" | jq -r '.[] | select(.focused==true) | .height')

# 3. Calculate 70% of the screen (Bash integer math)
target_w=$(( m_width * 70 / 100 ))
target_h=$(( m_height * 70 / 100 ))

# 4. Toggle the floating state
hyprctl dispatch 'hl.dsp.window.float({ action = "toggle" })'

# 5. ONLY resize if the window was previously TILED (false) 
# and is the correct class.
if [[ "$is_floating" == "false" ]] && [[ "$window_class" == "com.mitchellh.ghostty" || "$window_class" == "terminal-float" ]]; then
    hyprctl dispatch "hl.dsp.window.resize({ x = $target_w, y = $target_h, relative = false })"
    hyprctl dispatch 'hl.dsp.window.center({})'
fi

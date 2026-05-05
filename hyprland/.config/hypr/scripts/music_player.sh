#!/usr/bin/env bash

if pgrep ncspot >/dev/null; then
    hyprctl dispatch togglespecialworkspace music
else
    # Launch the music player in the background
    alacritty --class music_player -e ncspot &
    
    # Wait for the window to be created (timeout after 3 seconds)
    for _ in {1..30}; do
        if hyprctl clients | grep -q "class: music_player"; then
            break
        fi
        sleep 0.1
    done
    
    # Make sure the special workspace is open
    hyprctl dispatch togglespecialworkspace music
    # Force focus on the music player window
    hyprctl dispatch focuswindow class:music_player
fi

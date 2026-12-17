#!/usr/bin/env bash

# Configuration
SESSION_NAME="music"
WINDOW_CLASS="music.player"
TERMINAL="ghostty"

# Check if the terminal window with class "music_player" is running
if hyprctl clients | grep -q "class: $WINDOW_CLASS"; then
    # Window exists, so navigate/toggle the special workspace
    hyprctl dispatch 'hl.dsp.workspace.toggle_special("music")'
else
    # Start the terminal and attach to the tmux session
    "$TERMINAL" --class="$WINDOW_CLASS" -e rmpc
    
    # Wait for the window to be created
    for _ in {1..30}; do
        if hyprctl clients | grep -q "class: $WINDOW_CLASS"; then
            break
        fi
        sleep 0.1
    done
fi

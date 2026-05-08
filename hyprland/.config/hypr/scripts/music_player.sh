#!/usr/bin/env bash

# Configuration
SESSION_NAME="music"
WINDOW_CLASS="music_player"
TERMINAL="alacritty"

# Check if the terminal window with class "music_player" is running
if hyprctl clients | grep -q "class: $WINDOW_CLASS"; then
    # Window exists, so navigate/toggle the special workspace
    hyprctl dispatch togglespecialworkspace music
else
    # Window does not exist, ensure tmux session exists and launch terminal
    if ! tmux has-session -t "$SESSION_NAME" 2>/dev/null; then
        # Start session with ncspot
        tmux new-session -d -s "$SESSION_NAME" 'ncspot'
        
        # UI cleanup
        tmux set-option -t "$SESSION_NAME" status off
        tmux set-option -t "$SESSION_NAME" pane-border-status off
        
        # Use default colors for borders to handle transparency/themes correctly
        tmux set-option -t "$SESSION_NAME" pane-border-style "fg=default,bg=default"
        tmux set-option -t "$SESSION_NAME" pane-active-border-style "fg=default,bg=default"
        
        # Split with 1 line for cava
        tmux split-window -v -t "$SESSION_NAME" -l 1 -d 'cava'
    fi
    
    # Start the terminal and attach to the tmux session
    $TERMINAL --class "$WINDOW_CLASS" -e tmux attach-session -t "$SESSION_NAME" &
    
    # AGGRESSIVE RESIZE LOOP:
    # Terminal resizing during startup often breaks tmux pane proportions.
    # We "hammer" the bottom pane to exactly 4 lines for 2 seconds.
    (
        for i in {1..20}; do
            tmux resize-pane -t "$SESSION_NAME:.bottom" -y 4 2>/dev/null
            sleep 0.1
        done
    ) &
    
    # Wait for the window to be created
    for _ in {1..30}; do
        if hyprctl clients | grep -q "class: $WINDOW_CLASS"; then
            break
        fi
        sleep 0.1
    done
    
    # Show the special workspace
    hyprctl dispatch togglespecialworkspace music
    # Force focus on the music player window, like before
    hyprctl dispatch focuswindow class:$WINDOW_CLASS
fi

#!/bin/bash

# Log file for debugging
LOG_FILE="/tmp/wf-recorder.log"

# Ensure Videos directory exists
mkdir -p "$HOME/videos"

# Check if wf-recorder is running
if pgrep -x "wf-recorder" > /dev/null; then
  # If running, kill it to stop recording
  pkill -SIGINT -x wf-recorder
  notify-send "Screen Recording" "Recording saved."
  exit 0
fi

# Define filename with timestamp
FILENAME="$HOME/videos/recording_$(date +%Y-%m-%d_%H-%M-%S).mp4"
MODE="$1"

if [ "$MODE" == "fullscreen" ]; then
    notify-send "Screen Recording" "Fullscreen recording started..."
    wf-recorder -a"$(pactl get-default-sink).monitor" -f "$FILENAME" &> "$LOG_FILE" &
elif [ "$MODE" == "region" ]; then
    # Check if slurp is installed
    if ! command -v slurp &> /dev/null; then
        notify-send "Screen Recording" "Error: slurp not found."
        exit 1
    fi

    GEOMETRY=$(slurp)
    if [ -z "$GEOMETRY" ]; then
        # User cancelled selection
        exit 0
    fi
    
    notify-send "Screen Recording" "Region recording started..."
    wf-recorder -a"$(pactl get-default-sink).monitor" -g "$GEOMETRY" -f "$FILENAME" &> "$LOG_FILE" &
else
    echo "Usage: $0 [fullscreen|region]"
    exit 1
fi

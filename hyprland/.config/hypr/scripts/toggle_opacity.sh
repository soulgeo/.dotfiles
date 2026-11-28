#!/usr/bin/env bash

CONFIG_DIR="$HOME/.config/ghostty"
if [ -f "$CONFIG_DIR/config.ghostty" ]; then
    CONFIG_FILE="$CONFIG_DIR/config.ghostty"
elif [ -f "$CONFIG_DIR/config" ]; then
    CONFIG_FILE="$CONFIG_DIR/config"
else
    mkdir -p "$CONFIG_DIR"
    CONFIG_FILE="$CONFIG_DIR/config.ghostty"
    echo "background-opacity = 1.0" > "$CONFIG_FILE"
fi

if grep -Eq '^[[:space:]]*background-opacity[[:space:]]*=[[:space:]]*1(\.0+)?[[:space:]]*$' "$CONFIG_FILE"; then
    sed -i -E 's/^[[:space:]]*background-opacity[[:space:]]*=.*/background-opacity = 0.9/' "$CONFIG_FILE"
elif grep -Eq '^[[:space:]]*background-opacity[[:space:]]*=' "$CONFIG_FILE"; then
    sed -i -E 's/^[[:space:]]*background-opacity[[:space:]]*=.*/background-opacity = 1.0/' "$CONFIG_FILE"
else
    echo "background-opacity = 0.9" >> "$CONFIG_FILE"
fi

pkill -USR2 -x ghostty >/dev/null 2>&1 || true

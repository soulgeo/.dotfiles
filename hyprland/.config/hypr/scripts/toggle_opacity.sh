#!/usr/bin/env bash

OPACITY_FILE="$HOME/.config/alacritty/opacity.toml"

# If the file doesn't exist, create it with default 1.0
if [ ! -f "$OPACITY_FILE" ]; then
    echo -e "[window]\nopacity = 1.0" > "$OPACITY_FILE"
fi

# Check current state by searching the file
if grep -q "opacity = 1.0" "$OPACITY_FILE"; then
    echo -e "[window]\nopacity = 0.9" > "$OPACITY_FILE"
else
    echo -e "[window]\nopacity = 1.0" > "$OPACITY_FILE"
fi

#!/bin/sh
out="$1"
track="$2"
rel="$3"

if [ -s "$out" ]; then
    printf 'file://%s\n' "$out"
    exit 0
fi

tmp="${out}.part.$$"
rm -f "$tmp"

if [ -n "$track" ] && [ -f "$track" ] && command -v ffmpeg >/dev/null 2>&1; then
    if ffmpeg -loglevel error -y -i "$track" -an -vcodec copy "$tmp" 2>/dev/null && [ -s "$tmp" ]; then
        mv -f "$tmp" "$out"
        printf 'file://%s\n' "$out"
        exit 0
    fi
fi

if command -v mpc >/dev/null 2>&1; then
    if mpc readpicture "$rel" > "$tmp" 2>/dev/null && [ -s "$tmp" ]; then
        mv -f "$tmp" "$out"
        printf 'file://%s\n' "$out"
        exit 0
    fi
fi

rm -f "$tmp"

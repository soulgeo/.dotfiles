#!/usr/bin/env bash

printf '\033]0;aur-fzf-install\007'

# Optional: Disable fastfetch/neofetch for this session to keep it clean
export NO_FASTFETCH=1

if [ -f "$HOME/.zshrc" ]; then
    source "$HOME/.zshrc"
elif [ -f "$HOME/.bashrc" ]; then
    source "$HOME/.bashrc"
fi

clear

pacman -Slq | fzf --layout=reverse \
    --preview 'pacman -Si {}' \
    --preview-window=down:60%:wrap \
    --bind "enter:execute(bash -lc 'clear; yay -S \"{}\"' < /dev/tty > /dev/tty 2>&1)+abort"

echo
read -n 1 -s -r -p "Press any key to close..."

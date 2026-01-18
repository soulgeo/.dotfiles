#!/usr/bin/env bash

# 1. Stow dotfiles
echo "Stowing dotfiles..."
stow .

# 2. Initialize theme (this generates config files ignored by git)
echo "Initializing theme..."
if [ -f "$HOME/.local/bin/theme-switch" ]; then
    "$HOME/.local/bin/theme-switch" ashen
else
    echo "Error: theme-switch script not found in \$HOME/.local/bin"
fi

echo "Done!"

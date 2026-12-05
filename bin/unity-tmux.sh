#!/bin/bash
# Safely rebuild all arguments into an escaped string for tmux
CMD=$(printf "%q " "$@")
tmux new-session -A -s unity "$CMD"

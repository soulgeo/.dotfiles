#!/bin/sh
cur=$(mpc -f "%file%" current 2>/dev/null)
[ -n "$cur" ] || exit 0

pos=$(mpc -f "%position%\t%file%" playlist 2>/dev/null | awk -F"\t" -v c="$cur" '$2 == c {print $1; exit}')
[ -n "$pos" ] || exit 0

next_file=$(mpc -f "%position%\t%file%" playlist 2>/dev/null | awk -F"\t" -v p="$((pos + 1))" '$1 == p {print $2; exit}')
[ -n "$next_file" ] && printf '%s\n' "$next_file"

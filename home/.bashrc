#
# ~/.bashrc
#

export FZF_DEFAULT_OPTS="
  --color=bg+:-1,fg+:-1,hl:yellow,hl+:bright-yellow
  --color=info:blue,prompt:magenta,pointer:cyan
  --color=marker:green,spinner:cyan,header:blue
  --color=border:bright-black
"

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

alias ls='ls -lh --color=auto'
alias grep='grep --color=auto'
alias vim='nvim'
alias lgit='lazygit'
alias ldocker='lazydocker'
alias f='files'

alias tmnew='tmuxifier new-session'
alias tmedit='tmuxifier edit-session'
alias tmload='tmuxifier load-session'

alias dj='python manage.py'
alias dc='docker compose'

export EDITOR="nvim"
export SUDO_EDITOR="nvim"
export ELECTRON_OZONE_PLATFORM_HINT="auto"

if ps -o comm= -p $(ps -o ppid= -p $$) | grep -qi ghostty ; then
    if [ -z "${NO_FASTFETCH:-}" ]; then
        fastfetch
    fi
fi

export PATH="$HOME/.local/bin:$PATH"
export PATH="$HOME/go/bin:$PATH"
export PATH="$HOME/.tmux/plugins/tmuxifier/bin:$PATH"

wd-stop() {
  waydroid session stop
  echo "Waydroid stopped."
}

# Set up fzf key bindings and fuzzy completion
eval "$(fzf --bash)"

# Fast git-branch prompt: only runs git when inside a git repo, uses no-optional-locks
parse_git_branch() {
  # return nothing quickly if not a git repo
  git -C "$PWD" rev-parse --is-inside-work-tree >/dev/null 2>&1 || return
  # get short branch name, avoid locks where possible
  branch=$(git -C "$PWD" -c core.bare=false --no-optional-locks \
    rev-parse --abbrev-ref --symbolic-full-name HEAD 2>/dev/null) || return
  # print a leading space plus branch in parentheses (so PS1 doesn't need its own space)
  printf '\001\e[94m\002 git:(\001\e[91m\002%s\001\e[94m\002)' "$branch"
}

# PS1: note there is NO space immediately before $(parse_git_branch)
export PS1="\[\e[92m\]\w\$(parse_git_branch)\[\e[00m\] > "
# export PS1="\u@\h \[\e[91m\]\w\$(parse_git_branch)\[\e[00m\] > "


# Yazi auto-cd function
function y() {
    # Temporary file to store the last directory
    local tmpfile="/tmp/yazi-cwd-$$"

    # Run yazi and tell it to write the last directory to tmpfile
    yazi --cwd-file="$tmpfile" "$@"

    # If the tmpfile exists and contains a valid directory, cd to it
    if [ -f "$tmpfile" ]; then
        local last_dir
        last_dir=$(cat "$tmpfile")
        if [ -d "$last_dir" ]; then
            cd "$last_dir" || return
        fi
        rm -f "$tmpfile"
    fi
}


# tmux-sessionizer
bind '"\C-f":"tmux-sessionizer\n"'

eval "$(mise activate bash)"

# # Auto activate virtual environment
# if [ -d ".venv" ]; then
#     source .venv/bin/activate
# fi


export PATH="$PATH:$HOME/.dotnet/tools"

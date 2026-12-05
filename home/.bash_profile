#
# ~/.bash_profile
#

[[ -f ~/.bashrc ]] && . ~/.bashrc

## [Completion]
## Completion scripts setup. Remove the following line to uninstall
[ -f /home/TWEL/.dart-cli-completion/bash-config.bash ] && . /home/TWEL/.dart-cli-completion/bash-config.bash || true
## [/Completion]

# Add .NET Core SDK tools
export PATH="$PATH:/home/TWEL/.dotnet/tools"

# fcitx
export QT_IM_MODULE='fcitx'
export SDL_IM_MODULE='fcitx'
export XMODIFIERS='@im=fcitx'

# Unity CLI
case ":${PATH}:" in *:"$HOME/.local/bin":*) ;; *) export PATH="$HOME/.local/bin:$PATH" ;; esac

# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

#Seting env vars and aliases
export EDITOR="lvim"
export VISUAL="lvim"
export LIBVA_DRIVER_NAME="nvidia"
alias vim='lvim'
alias vi='lvim'
alias ls='eza --icons -1'
alias ra='ranger'
# Set bat instead of cat
alias cat='bat'

# script aliases
alias backup='~/.scripts/backup.sh'
alias wallpaperize='~/.scripts/wallpaper.sh'
alias dotsync='~/.dotfiles/sync.sh'

# git alias
alias gg='git fetch && git rebase'

# set terminal
export TERMINAL=/usr/bin/kitty

# other path/home variables
#appending to path
export GOPATH=~/go
#set config home
export XDG_CONFIG_HOME="${HOME}/.config/"

export PATH=/home/michmich455/.local/bin:$PATH
export PATH=/usr/bin:$PATH
export PATH=/home/michmich455/.scripts:$PATH
export PATH="$PATH:$HOME/.spicetify"
export PATH="$PATH:$HOME/go/bin"

# pyenv
eval "$(pyenv init -)"  
eval "$(pyenv virtualenv-init -)"

# fzf stuff
source ~/.scripts/fzf_opts.sh

# Created by newuser for 5.8
source /usr/share/zsh-theme-powerlevel10k/powerlevel10k.zsh-theme
set -o vi

# claude bindings
alias cr='claude --resume'
alias dotfile='vim ~/.zshrc'
alias claude-local='ANTHROPIC_BASE_URL=http://localhost:8080 \
  ANTHROPIC_AUTH_TOKEN=local \
  ANTHROPIC_MODEL=qwen3.5-9b \
  ANTHROPIC_DEFAULT_HAIKU_MODEL=qwen3.5-9b \
  CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 \
  claude'

# zshvim bindings
# remove o key to prevent it from messing with Alt+O command in normal mode
bindkey -M vicmd -r o
bindkey -M vicmd -r O
# ?
KEYTIMEOUT=10

#autosuggestions stuff
source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
export ZSH_AUTOSUGGEST_STRATEGY=(history completion)
HISTFILE=~/.zsh_history
HISTSIZE=1000
SAVEHIST=1000
setopt SHARE_HISTORY

# alias for opening in ranger
alias open='function _open(){ 
PASSED=$1

if [ ! -z "${PASSED}" ]

then

  if [ -d "${PASSED}" ]

  then 
    thunar $1 &>/dev/null & disown && exit

  else 
    rifle $1

  fi

fi

};_open'

alias o='open'


# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh
source /usr/share/nvm/init-nvm.sh
source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# The next line enables shell command completion for gcloud.
if [ -f '/home/michmich455/google-cloud-sdk/completion.zsh.inc' ]; then . '/home/michmich455/google-cloud-sdk/completion.zsh.inc'; fi

# The next line updates PATH for the Google Cloud SDK.
if [ -f '/home/michmich455/google-cloud-sdk/path.zsh.inc' ]; then . '/home/michmich455/google-cloud-sdk/path.zsh.inc'; fi

# RustDesk to Mac Studio (sandobears-mac-studio). Order:
# 1) Tailscale IP (works anywhere once Tailscale routes)
# 2) the Mac's LAN address as Tailscale reports it ("direct 192.168.x.x:41641")
# 3) scan the home LAN for RustDesk's port; pick the sole host, or the one whose LAN name starts with sandobea
unalias sandobear 2>/dev/null
sandobear() {
  local ts=100.88.190.96 host
  _rd_open() { timeout 2 bash -c "exec 3<>/dev/tcp/$1/21118" 2>/dev/null; }
  if _rd_open $ts; then host=$ts
  else
    host=$(tailscale status 2>/dev/null | awk -v ip=$ts '$1==ip {for(i=1;i<NF;i++) if($i=="direct") print $(i+1)}')
    host=${host%:*}
    if [[ $host != 192.168.* ]] || ! _rd_open $host; then
      local -a found=(${(f)"$(for i in {2..254}; do (timeout 1 bash -c "exec 3<>/dev/tcp/192.168.1.$i/21118" 2>/dev/null && echo 192.168.1.$i) & done; wait)"})
      if (( ${#found} > 1 )); then   # the old Mac also runs RustDesk; prefer the one named sandobea*
        local h; for h in $found; do [[ $(getent hosts $h | awk '{print $2}') == sandobea* ]] && { found=($h); break; }; done
      fi
      if (( ${#found} != 1 )); then
        echo "sandobear: can't pick the Mac; RustDesk on: ${found:-nothing}" >&2; return 1
      fi
      host=$found[1]
    fi
  fi
  echo "sandobear -> $host"
  # X11 (XWayland under Sway), as on i3: native Wayland RustDesk takes over all keys
  # (Sway shortcuts stop working) and its toolbar ignores clicks
  GDK_BACKEND=x11 rustdesk --connect "$host" >/dev/null 2>&1 &!
}

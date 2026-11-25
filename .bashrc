# Omarchy environment (OMARCHY_PATH + PATH), needed even for non-interactive shells
[[ -r /usr/share/omarchy/default/bash/env-bootstrap ]] && source /usr/share/omarchy/default/bash/env-bootstrap

# If not running interactively, don't do anything else (leave this above the rc source)
[[ $- != *i* ]] && return

# All the default Omarchy aliases and functions
# (don't mess with these directly, just overwrite them here!)
# /etc/omarchy.conf is written by omarchy-dev-link. When absent, force the
# package default instead of preserving a stale inherited dev-link value before
# we decide which rc file to source.
if [[ -f /etc/omarchy.conf ]]; then
  source /etc/omarchy.conf
  export OMARCHY_PATH="${OMARCHY_PATH:-/usr/share/omarchy}"
else
  export OMARCHY_PATH=/usr/share/omarchy
fi
source "$OMARCHY_PATH/default/bash/rc"

# Add your own exports, aliases, and functions here.
#
# Make an alias for invoking commands you use constantly
# alias p='python'

export NVM_DIR="$HOME/.config/nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion

export MANPAGER='nvim +Man!'

alias transcode="$HOME/scripts/transcode_video.sh"
alias bgmv="$HOME/scripts/big_move.sh"


# Unity CLI
case ":${PATH}:" in *:"$HOME/.local/bin":*) ;; *) export PATH="$HOME/.local/bin:$PATH" ;; esac

# c = claude, bypass permissions (overrides omarchy opencode alias)
alias c=cld

# a = agent-runner, attached (Ctrl-b d sends it to the background; overrides omarchy agent alias)
alias a='agent-runner --attach'

# t [session] = attach (to named session if given), else new "Work"
unalias t 2>/dev/null
t() { tmux attach ${1:+-t "$1"} || tmux new -s "${1:-Work}"; }

# Machine-specific stuff (SDK paths, installer PATH lines) lives here, untracked
[ -f ~/.bashrc.local ] && . ~/.bashrc.local

# Claude Code temp folders on disk, not the 16 GB /tmp tmpfs (filled it and broke every tool call)
export CLAUDE_CODE_TMPDIR="$HOME/.cache/claude-tmp"

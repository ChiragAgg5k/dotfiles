# Oh My Zsh. Extend fpath first so its compinit picks up every completion.
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="robbyrussell"
zstyle ':omz:update' mode disabled
DISABLE_UNTRACKED_FILES_DIRTY="true"
DISABLE_AUTO_TITLE="true"
plugins=(macos zsh-autosuggestions aliases)
fpath=(
  ~/.zfunc
  ~/.local/share/zsh/site-functions
  ~/.docker/completions
  ~/.grok/completions/zsh
  $fpath
)
source "$ZSH/oh-my-zsh.sh"

export CLAUDE_CODE_DISABLE_TERMINAL_TITLE=1

# Agents (Claude Code sets CLAUDECODE) need plain ls/cat output for scripting.
if [[ -z $CLAUDECODE ]]; then
  alias la="eza -la --no-user --header --icons -1 -l"
  alias ls="eza --no-user --header --icons -1 -l"
  alias cat="bat"
fi

# The commands typed most often, per ~/.zsh_history.
alias c="claude --dangerously-skip-permissions"
alias cr="claude --dangerously-skip-permissions --resume"
alias cx="codex --yolo"
alias gpl="git pull"
alias gcm="git checkout main"
alias uni="cd ~/Desktop/university"
alias cler="clear"

alias pnpx="pnpm dlx"
# go-task without a global install
alias task="go run github.com/go-task/task/v3/cmd/task@latest"

tilt() {
  if [[ "$1" == "up" ]]; then
    shift
    command tilt up --stream=false "$@"
  else
    command tilt "$@"
  fi
}

[ -s "$BUN_INSTALL/_bun" ] && source "$BUN_INSTALL/_bun"

# NVM_DIR is exported in .zshenv.
[ -s "$NVM_DIR/nvm.sh" ] && source "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && source "$NVM_DIR/bash_completion"

# First match wins: installers' own bin directories, then the system, then Go and gcloud
# (gcloud's holds gke-gcloud-auth-plugin for kubectl). `path` is zsh's array view of PATH.
path=(
  ~/.opencode/bin
  ~/.grok/bin
  ~/.strix/bin
  ~/.local/bin
  ~/.spin/bin
  $path
  "${GOPATH:-$HOME/go}/bin"
  /opt/homebrew/share/google-cloud-sdk/bin
)
# Drop duplicates and missing directories: `kubectl plugin list` scans every entry.
typeset -U path
path=($^path(N-/))

[[ -f ~/.config/zsh/pane-title.zsh ]] && source ~/.config/zsh/pane-title.zsh

# Never committed: API keys in .zshrc.secrets, machine or work specific aliases in .zshrc.local.
[ -f ~/.zshrc.secrets ] && source ~/.zshrc.secrets
[ -f ~/.zshrc.local ] && source ~/.zshrc.local

# gh prefers $GITHUB_TOKEN over its keyring, so a stale value silently breaks it.
if [ -n "$GITHUB_TOKEN" ]; then
  print -P "%F{yellow}⚠ GITHUB_TOKEN is set — this overrides gh's keyring auth. Run \`unset GITHUB_TOKEN\` if unintended.%f"
fi

# Docker Hub account switcher (https://github.com/ChiragAgg5k/docker-use)
(( $+commands[docker-use] )) && eval "$(command docker-use init zsh)"

[[ $OSTYPE == darwin* ]] && /usr/bin/ssh-add -q --apple-load-keychain 2>/dev/null

# Must stay last, after everything that sets up ZLE widgets.
source /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

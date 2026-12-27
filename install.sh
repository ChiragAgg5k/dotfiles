#!/usr/bin/env bash
#
# Dotfiles installer — symlinks tracked config files into place, then
# (optionally) installs Homebrew packages from the Brewfile.
#
# Usage:
#   ./install.sh            # symlink everything, then prompt for `brew bundle`
#   ./install.sh --link     # symlink only, skip Homebrew
#   ./install.sh --brew     # run `brew bundle` only, skip symlinking
#   ./install.sh --check    # list what is not linked, exit 1 if anything drifted
#   ./install.sh --dry-run  # print what would happen, change nothing
#
# Env overrides (handy for testing):
#   DOTFILES_DIR     repo location          (default: this script's directory)
#   DOTFILES_TARGET  where links are placed  (default: $HOME)
#
set -euo pipefail

DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}"
TARGET="${DOTFILES_TARGET:-$HOME}"

DO_LINK=true
DO_BREW=ask
DRY_RUN=false
CHECK=false
for arg in "$@"; do
  case "$arg" in
    --link)    DO_BREW=false ;;
    --brew)    DO_LINK=false; DO_BREW=true ;;
    --check)   CHECK=true ;;
    --dry-run) DRY_RUN=true ;;
    -h|--help) sed -n '3,15p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

# Map of repo-relative source -> target-relative destination.
LINKS=(
  "shell/.zshrc:.zshrc"
  "shell/.zshenv:.zshenv"
  "shell/.zprofile:.zprofile"
  "git/.gitconfig:.gitconfig"
  "git/.gitignore_global:.gitignore_global"
  "config/rex/init.lua:.config/rex/init.lua"
  "config/tmux/tmux.conf:.tmux.conf"
  "config/zed/keymap.json:.config/zed/keymap.json"
  "config/zsh/pane-title.zsh:.config/zsh/pane-title.zsh"
  "agents/AGENTS.md:.agents/AGENTS.md"
  "agents/AGENTS.md:.codex/AGENTS.md"
  "agents/AGENTS.md:.gemini/GEMINI.md"
  "agents/AGENTS.md:.config/opencode/AGENTS.md"
  "claude/CLAUDE.md:.claude/CLAUDE.md"
  "claude/settings.json:.claude/settings.json"
  "claude/skills/pr:.codex/skills/pr"
  "claude/skills/pr:.gemini/skills/pr"
)

# Copied, not linked. Zed's live settings hold an API key, which must not reach this public repo.
SEEDS=(
  "config/zed/settings.json:.config/zed/settings.json"
)

SWEEPS=(worktree docker)

for path in "$DOTFILES_DIR"/bin/*; do
  [ -f "$path" ] && LINKS+=("bin/${path##*/}:.local/bin/${path##*/}")
done

# Claude Code hooks and skills are linked one by one so ~/.claude/skills can also
# hold third-party skills and app-synced ones that this repo doesn't track.
for path in "$DOTFILES_DIR"/claude/hooks/* "$DOTFILES_DIR"/claude/skills/*; do
  case "$path" in */__pycache__) continue ;; esac
  [ -e "$path" ] && LINKS+=("${path#"$DOTFILES_DIR"/}:.${path#"$DOTFILES_DIR"/}")
done

info()  { printf '\033[34m•\033[0m %s\n' "$1"; }
ok()    { printf '\033[32m✓\033[0m %s\n' "$1"; }
warn()  { printf '\033[33m!\033[0m %s\n' "$1"; }
run()   { if [ "$DRY_RUN" = true ]; then echo "  would: $*"; else "$@"; fi; }

link_files() {
  local backup_dir
  backup_dir="$TARGET/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
  info "Linking dotfiles from $DOTFILES_DIR into $TARGET"
  for pair in "${LINKS[@]}"; do
    local src="$DOTFILES_DIR/${pair%%:*}"
    local dest="$TARGET/${pair##*:}"
    if [ ! -e "$src" ]; then warn "missing source, skipping: $src"; continue; fi

    # Already correctly linked? Nothing to do (idempotent).
    if [ -L "$dest" ] && [ "$(readlink "$dest")" = "$src" ]; then
      ok "already linked: ${pair##*:}"
      continue
    fi

    run mkdir -p "$(dirname "$dest")"

    # Back up an existing real file or wrong symlink before replacing it.
    if [ -e "$dest" ] || [ -L "$dest" ]; then
      run mkdir -p "$backup_dir/$(dirname "${pair##*:}")"
      run mv "$dest" "$backup_dir/${pair##*:}"
      warn "backed up existing ${pair##*:} -> $backup_dir/${pair##*:}"
    fi

    run ln -s "$src" "$dest"
    ok "linked ${pair##*:}"
  done

  for pair in "${SEEDS[@]}"; do
    [ -e "$TARGET/${pair##*:}" ] && continue
    run mkdir -p "$(dirname "$TARGET/${pair##*:}")"
    run cp "$DOTFILES_DIR/${pair%%:*}" "$TARGET/${pair##*:}"
    ok "copied ${pair##*:}"
  done
}

# Report drift: files that should be links into this repo but aren't, and sweeps that aren't scheduled.
check() {
  local drifted=0 pair name
  for pair in "${LINKS[@]}"; do
    [ "$(readlink "$TARGET/${pair##*:}" 2>/dev/null)" = "$DOTFILES_DIR/${pair%%:*}" ] && continue
    warn "not linked: ${pair##*:}"
    drifted=1
  done
  for name in "${SWEEPS[@]}"; do
    launchctl print "gui/$(id -u)/dev.dotfiles.$name-sweep" >/dev/null 2>&1 && continue
    warn "not scheduled: $name-sweep"
    drifted=1
  done
  [ "$drifted" = 0 ] && ok "everything is linked and scheduled"
  return "$drifted"
}

# Schedule the daily sweeps. launchd cannot read ~/Desktop, so its plist is a copy, not a link into
# this repo, and it starts the script through an app, which macOS does let read ~/Desktop.
schedule_sweeps() {
  local name label app plist
  for name in "${SWEEPS[@]}"; do
    label="dev.dotfiles.$name-sweep"
    app="$HOME/Applications/$(tr '[:lower:]' '[:upper:]' <<<"${name:0:1}")${name:1}Sweep.app"
    plist="$HOME/Library/LaunchAgents/$label.plist"
    if [ ! -d "$app" ]; then
      run mkdir -p "$HOME/Applications"
      run osacompile -o "$app" -e "do shell script \"export PATH=/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin; exec \$HOME/.local/bin/$name-sweep >> \$HOME/Library/Logs/$name-sweep.log 2>&1\""
    fi
    if [ -L "$plist" ] || ! cmp -s "$DOTFILES_DIR/config/launchd/$label.plist" "$plist"; then
      run mkdir -p "$(dirname "$plist")"
      run rm -f "$plist"
      run cp "$DOTFILES_DIR/config/launchd/$label.plist" "$plist"
      run launchctl bootout "gui/$(id -u)/$label" 2>/dev/null || true
    fi
    if ! launchctl print "gui/$(id -u)/$label" >/dev/null 2>&1; then
      run launchctl bootstrap "gui/$(id -u)" "$plist"
    fi
    ok "scheduled $name-sweep"
  done
}

brew_bundle() {
  if ! command -v brew >/dev/null 2>&1; then
    warn "Homebrew not found. Install it first:"
    echo '    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"'
    return
  fi
  info "Installing packages from Brewfile (this can take a while)…"
  run brew bundle --file "$DOTFILES_DIR/Brewfile"
  ok "Homebrew packages installed"
}

if [ "$CHECK" = true ]; then
  check
  exit
fi

if [ "$DO_LINK" = true ]; then
  link_files
  # Launch agents belong to the logged-in user, so leave them alone when linking somewhere else.
  [ "$TARGET" = "$HOME" ] && schedule_sweeps
fi

if [ "$DO_BREW" = ask ] && [ "$DRY_RUN" = false ]; then
  read -r -p "Run \`brew bundle\` to install packages now? [y/N] " reply
  [[ "$reply" =~ ^[Yy]$ ]] && DO_BREW=true || DO_BREW=false
fi
[ "$DO_BREW" = true ] && brew_bundle

echo
ok "Done."
cat <<'NEXT'

Next steps (one-time, not handled by this script):
  • Install Oh My Zsh:
      sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
  • Install the zsh-autosuggestions plugin into Oh My Zsh's custom dir:
      git clone https://github.com/zsh-users/zsh-autosuggestions \
        "${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/zsh-autosuggestions"
  • Add API keys to ~/.zshrc.secrets and machine-specific aliases to ~/.zshrc.local (never committed)
  • In Zed, set POSTHOG_AUTH_HEADER in ~/.config/zed/settings.json if you use the PostHog MCP server.
  • Restart your shell:  exec zsh
NEXT

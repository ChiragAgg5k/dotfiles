# dotfiles

My personal macOS dotfiles — zsh, git, and a handful of app configs, wired up with a single idempotent install script.

## What's inside

```
.
├── install.sh                # links everything into place, schedules the sweeps, runs brew bundle
├── Brewfile                  # taps, formulae, apps, editor extensions, language tools
├── shell/                    # .zshrc, .zshenv (every shell), .zprofile (login shells)
├── git/                      # .gitconfig (SSH signing, gh credentials), .gitignore_global
├── config/
│   ├── rex/init.lua          # terminal keybinds
│   ├── tmux/tmux.conf
│   ├── zsh/pane-title.zsh    # pane title with branch and PR, bell after long commands
│   ├── zed/                  # settings.json (copied, not linked) and keymap.json
│   └── launchd/              # daily sweep schedules
├── agents/AGENTS.md          # rules shared by Claude Code, Codex, Gemini and OpenCode
├── claude/                   # linked into ~/.claude
│   ├── CLAUDE.md             # imports AGENTS.md, adds what only applies to Claude Code
│   ├── settings.json
│   ├── hooks/                # guards: commit format, CI polling, merges, heavy runs, repo layout
│   └── skills/
└── bin/                      # linked into ~/.local/bin
    ├── pr-status             # PR checks, review and merge state in one report
    ├── agents-move           # continue a local Claude session on the agent box
    ├── worktree-sweep        # daily: remove finished git worktrees
    └── docker-sweep          # daily: remove unused Docker objects
```

Hooks and skills are linked one by one, so `~/.claude` can also hold third-party ones this repo doesn't track. `settings.local.json`, memory and session data stay local. The [PR skill](https://www.aihero.dev/skills-pr) is third-party; see its [credits](claude/skills/pr/CREDITS.md).

## Everyday use

| Command | What it does |
|---|---|
| `./install.sh --check` | List anything that is no longer linked or scheduled |
| `./install.sh --link` | Fix it; replaced files go to `~/.dotfiles-backup/<timestamp>/` |
| `c`, `cr`, `cx` | Claude Code, resume a Claude Code session, Codex |
| `gpl`, `gcm` | `git pull`, `git checkout main` |

Installers that append to `~/.zshrc` now edit this repo, so `git diff` shows what they added.

## Installation

1. **Install Apple's Command Line Tools** (prerequisite for git & Homebrew):

   ```bash
   xcode-select --install
   ```

2. **Clone the repo:**

   ```bash
   git clone https://github.com/ChiragAgg5k/dotfiles.git ~/Desktop/personal/dotfiles
   cd ~/Desktop/personal/dotfiles
   ```

3. **Run the installer.** It links every tracked file into place (backing up
   anything it would overwrite), schedules the daily sweeps, then offers to install
   the Brewfile packages:

   ```bash
   ./install.sh
   ```

   See exactly what it would do without changing anything:

   ```bash
   ./install.sh --dry-run
   ```

   Other flags: `--link` (skip Homebrew), `--brew` (Brewfile only), `--check` (report drift).

4. **Install Homebrew** (if you skipped it above and don't have it yet):

   ```bash
   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
   brew bundle --file ~/Desktop/personal/dotfiles/Brewfile
   ```

## Post-install (one-time)

The shell config expects a few things the installer doesn't manage:

- **Oh My Zsh:**

  ```bash
  sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
  ```

- **zsh-autosuggestions** plugin (referenced by `.zshrc`):

  ```bash
  git clone https://github.com/zsh-users/zsh-autosuggestions \
    "${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/zsh-autosuggestions"
  ```

  `zsh-syntax-highlighting` and `eza`/`bat` come from the Brewfile.

- **Untracked shell files:** API keys go in `~/.zshrc.secrets`, and machine or work
  specific aliases in `~/.zshrc.local`. `.zshrc` sources both when they exist.

- **PostHog MCP in Zed** (optional): set `POSTHOG_AUTH_HEADER` in
  `~/.config/zed/settings.json`. That file is copied rather than linked so the key
  never reaches this repo.

Then restart your shell: `exec zsh`.

## Notes

- The installer is idempotent — re-running it relinks anything that drifted and
  leaves correct links untouched.
- Symlinks point at wherever the repo is cloned, so after moving the clone re-run
  `./install.sh --link` to repoint them.
- Repos are laid out as `~/Desktop/appwrite/<org>/<repo>` for work and
  `~/Desktop/personal/<name>` for personal projects.

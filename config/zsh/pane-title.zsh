# Pane title: directory · branch [*] · PR #n
_pane_title() {
  setopt local_options extended_glob
  local title=${PWD##*/}
  local branch=$(git symbolic-ref --short HEAD 2>/dev/null)
  if [[ -n $branch ]]; then
    title+=" · $branch"
    git --no-optional-locks diff --quiet HEAD 2>/dev/null || title+=" *"
    # The PR number is looked up in the background, at most every five minutes per branch.
    local cache="${TMPDIR:-/tmp}/pane-title-${${PWD}//\//-}-${branch//\//-}"
    if [[ -z $cache(#qN.mm-5) ]]; then
      { gh pr view --json number -q '"PR #\(.number)"' > "$cache" 2>/dev/null || touch "$cache" } &!
    fi
    [[ -s $cache ]] && title+=" · $(<$cache)"
  fi
  printf '\033]1;%s\a' "$title"
}

# Ring the bell when a command took more than ten seconds.
_bell_start() { _bell_started=$SECONDS }
_bell_ring() {
  [[ -n $_bell_started ]] && (( SECONDS - _bell_started > 10 )) && printf '\a'
  unset _bell_started
}

autoload -Uz add-zsh-hook
add-zsh-hook preexec _bell_start
add-zsh-hook precmd _bell_ring
add-zsh-hook precmd _pane_title

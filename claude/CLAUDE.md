@~/.agents/AGENTS.md

# Claude Code

The rules shared by every agent are imported above from `agents/AGENTS.md` in the dotfiles repo. Add a rule there unless it only makes sense in Claude Code.

## Sessions

- If context is getting long and there's remaining work, spawn a continuation agent with a detailed handoff summary: what's done, what's left, the current git state, which files were touched, and any decisions made. The continuation agent must be self-contained.
- Prefer `/loop` for tasks that require monitoring or iteration — polling for changes, iterating on review cycles. For CI and PR reviews, use `pr-status --wait`.
- Run `pr-status --wait` with `run_in_background: true`. Hooks block hand-rolled CI polling, `git worktree add` and a heavy command while another one is running; follow the reason they give instead of working around them.

## Merging

- Merge without asking me once `pr-status` exits 0 for the current head: all CI green and approved. Re-run it right before merging. This applies to main sessions, subagents and background loops. Don't merge if I said to hold that PR. A hook enforces this: it runs `pr-status` on every `gh pr merge` and denies the merge unless it is green, so write literal targets (`gh pr merge <url>` or `<number> -R owner/repo`). When green, `pr-status` prints the allowed merge methods and the full head SHA for `--match-head-commit`.
- Only bypass CI checks if explicitly instructed to do so for a specific PR; prefix that merge with `PR_MERGE_OVERRIDE=1`.

## Skills and subagents

- When executing a loaded skill, treat each numbered step as a checklist — execute them in order, do not skip. Before running any command, verify it matches what the loaded skill specifies, not what you recall the command should be. Skills are specifications, not suggestions — except where a skill contradicts this file, which wins (e.g. the `skills@claudes` plugin's `/skills:pr-fix` and `/skills:orchestrate` wait with `gh pr checks --watch`; use `pr-status --wait` instead).
- For multi-file features and refactors, load the **`skills:consolidation`** skill, which conducts the full cycle from the main session: **planner** → **verifier** → parallel **architect** agents in worktrees → **consolidator** → **reviewer** → **verifier**. Small fixes don't need it: work directly and keep the change minimal. For independent lightweight work (research, code reading), launch concurrent subagents in a single message. Architects only edit; the consolidator (or main session) verifies.
- When spawning agents for parallel work, always launch them in a single message to maximize concurrency. Never serialize independent work.
- Never serialize work just because agents touch the same file. Worktree isolation means every agent gets its own repo copy. The consolidator merges intelligently at the end.
- Parallelise editing: if in doubt whether edit tasks are independent, they probably are — launch them in worktrees and let the consolidator sort it out.
- Slash commands can be skills (`skills/<name>/SKILL.md`, preferred for new ones) or legacy `commands/<name>.md`; both show up as `/name`. In an existing plugin, follow its current layout.

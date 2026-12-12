# Pull requests

Before drafting or editing any PR description, including a draft, read and apply the installed `pr` skill in your agent's skills directory. If skill discovery has not refreshed, read `~/.codex/skills/pr/SKILL.md` directly. Use a small visual summary, actual before/after evidence and an assessment of reversibility and blast radius. Preserve required repository sections. Label simulated or pending evidence. The skill does not authorize publishing, merging or deploying.

# Rollout cleanup

Prefer no new environment variable. Reuse an existing control only when scope, lifetime and rollback match. Document the reason, safe default, owner, rollback, removal trigger and next review for each temporary switch in the PR and rollout tracker.

During recurring migration reviews, audit open PRs every two hours. Prioritize those older than 15 hours. Check the current diff, base branch, dependencies, deployed behavior, review and CI before recommending action. Age alone never justifies closing a PR.

Review flags, temporary routing, probes, logs, metrics, duplicate paths and fixtures at each rollout decision. After the decision and rollback window, retire obsolete deployment settings and code in safe order. Verify removal and preserve permanent operator controls, parity coverage and required rollback paths.

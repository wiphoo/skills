---
name: dev-lifecycle
description: Use when managing the full development lifecycle as an agent — starting a task from a GitHub issue or Jira ticket, handling PR review feedback in a conversation, or updating a work item after a merge.
---

# Dev Lifecycle — Umbrella Skill

Routes a code change through task coding, PR review feedback and post-merge updates. The steps and commands live in the delegated skills; this file holds only the routing and what they do not cover.

## Subcommands (exact keywords required)

These are keywords for the agent, **not a shell command**. There is no `dev-lifecycle` executable; do not try to run one.

| Subcommand | Argument |
|------------|----------|
| `dev-lifecycle task <provider>` | `github` or `jira` |
| `dev-lifecycle pr-feedback <reviewer>` | `human` or `codex` |
| `dev-lifecycle post-merge <provider>` | `github` or `jira` |

An unknown subcommand, or a missing or unknown argument, is an error: say so and stop.

## Delegation Map

Read the target `SKILL.md` and follow it, together with the notes below for that subcommand.

| Subcommand | Argument | Delegates To | Needs |
|------------|----------|--------------|-------|
| `task` | github | [`base/task-coding`](../base/task-coding/SKILL.md) | GitHub MCP |
| `task` | jira | [`extensions/jira/jira-task-coding`](../extensions/jira/jira-task-coding/SKILL.md) | Jira MCP, GitHub MCP |
| `pr-feedback` | human | [`extensions/github/address-pr-feedback`](../extensions/github/address-pr-feedback/SKILL.md) | authenticated `gh` |
| `pr-feedback` | codex | [`extensions/codex/iterate-codex-feedback`](../extensions/codex/iterate-codex-feedback/SKILL.md) | authenticated `gh`, `jq` |
| `post-merge` | github | [`base/post-merge-update`](../base/post-merge-update/SKILL.md) | GitHub MCP |
| `post-merge` | jira | [`extensions/post-merge-update`](../extensions/post-merge-update/SKILL.md) | `gh`, `curl`, `jq`, `JIRA_BASE_URL`, `JIRA_API_TOKEN`, `JIRA_USER_EMAIL` |

## `task`: work in a worktree

Also use the `writing-plans` skill for the target's planning step and `subagent-driven-development` for its implementation step (neither is part of this repository).

**In place of the target's "Create a branch" step**, and before planning, create a task worktree and enter it. Use the target's branch naming and base branch.

```bash
git worktree add ../<worktree-name> -b <branch-name> <base-branch> && cd ../<worktree-name> \
  || { echo "❌ Could not create and enter the task worktree"; exit 1; }
```

Run every following step (plan, implement, commit, create the PR) from inside this worktree.

If linking the PR to the work item fails, report it and stop; do not claim it is linked.

After the PR is created and linked, run this from inside the task worktree. It returns to the main checkout, then removes the worktree:

```bash
WORKTREE=$(git rev-parse --show-toplevel)
cd "$(git worktree list --porcelain | sed -n '1s/^worktree //p')" && git worktree remove "$WORKTREE"
```

## `pr-feedback`

If a reply fails, leave that thread unresolved. This applies to both targets.

## `post-merge`

If the work-item comment fails, do not transition the status or sync the branch. If the transition fails, stop and report it.

## License
MIT License (see `skills/LICENSE`)

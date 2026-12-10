---
name: post-merge-update
description: After a pull request or merge request is merged, update its linked work item in Jira, GitHub Issues, GitLab, Linear, or another tracker, then synchronize the local base branch. Use when the user says a PR/MR was merged or asks to perform post-merge issue updates.
---

# Post-Merge Work-Item Update

## Quick start

Provide the merged PR/MR and desired target status when known:

```text
PR/MR: <provider, repository, and number or URL>
Target status: <source-specific status>
Work item: <optional URL or identifier>
```

## Workflow

### 1. Resolve the merge request

Use the provider's native integration first. For GitHub, use GitHub MCP rather than `gh` or direct API calls. Read the PR/MR number, title, body, source branch, base branch, merge state, merge commit, and linked issues.

If the provider or repository is ambiguous, ask. Do not infer a work item from an unrelated repository or branch.

### 2. Validate the merge

Continue only when the PR/MR is confirmed merged. If it is open, closed without merge, or unavailable, stop and report the exact state. Use the actual base branch from the merge request; never assume `main`.

### 3. Postcheck

Read what CI did on the merge commit before reporting anything as done. Use the provider's native integration first (for GitHub, GitHub MCP). If it cannot read check runs or job logs, say so, show the command, and only then use a read-only fallback such as `gh run list --commit <sha>`; never use a write command for this step.

For each workflow and job on the merge commit, report passed, failed, or still queued or running. State the cause of a failure only after its log has been read; otherwise write "not read". Name what is unverified: jobs that had not finished, checks that do not run on the base branch, and anything this step cannot read. A merge alone is never evidence that the change works. If any job failed or has not finished, put that result in the work-item comment and ask before applying a status transition.

### 4. Resolve the work item and source

Use, in order:

- An explicitly supplied work-item URL or identifier
- A linked issue shown by the PR/MR provider
- A work-item reference in the source branch, title, body, or commit message

Confirm the identifier and tracker before writing. If no unambiguous item is found, report the merge and ask for the item rather than updating a guessed record.

### 5. Update the source record

Read the work item with its native integration. Add a concise comment containing the PR/MR link, merge commit when available, base branch, and next validation step. If a target status was supplied, fetch available transitions and use the exact source-specific transition matching it. If it is unavailable, report the available choices and do not force a status.

Do not assume Jira, Jira status names, or Jira commands for GitHub Issues, GitLab, Linear, or another tracker. If the source supports comments but not status transitions, add the comment and report that limitation.

### 6. Synchronize the local repository

Before changing branches, check for local modifications and do not discard them. A bare `git pull` follows the branch's configured upstream, which may be a fork or mirror, so pull only from a remote whose host and repository path match the merge request's repository. If no remote matches, do not sync this checkout.

```bash
[[ -z "$(git status --porcelain)" ]] || { echo "❌ Dirty worktree (incl. untracked files) — not switching branches"; exit 1; }  # git switch would carry local edits onto the base branch
PR_HOST="<host>"              # from the PR/MR URL, e.g. github.com
PR_REPO="<repository-path>"   # from the PR/MR URL, e.g. owner/repo or group/subgroup/repo
SYNC_REMOTE=""
for R in $(git remote); do
  # Drop a trailing .git or / and any user@ in https:// or ssh:// URLs
  U=$(git remote get-url "$R" | sed -E 's#(\.git)?/?$##; s#^(https|ssh)://[^/@]+@#\1://#')
  case "${U,,}" in
    "https://${PR_HOST,,}/${PR_REPO,,}"|"ssh://${PR_HOST,,}/${PR_REPO,,}"|"git@${PR_HOST,,}:${PR_REPO,,}") SYNC_REMOTE="$R"; break ;;
  esac
done
[[ -n "$SYNC_REMOTE" ]] || { echo "❌ No remote points to $PR_HOST/$PR_REPO — not syncing"; exit 1; }
git switch <base-branch> && git pull --ff-only "$SYNC_REMOTE" <base-branch> \
  || { echo "❌ Could not sync <base-branch> from $SYNC_REMOTE"; exit 1; }
```

If the worktree is dirty, no remote matches, the branch is unavailable, or the pull cannot fast-forward, stop and report the condition without resetting or overwriting local work.

## Completion Report

Report:

- PR/MR and confirmed merge state
- CI results on the merge commit (passed, failed, queued), and what is unverified or not read
- Work-item source and canonical identifier
- Comment and status transition result
- Base branch synchronization result
- Any unresolved ambiguity, unavailable integration, or validation follow-up

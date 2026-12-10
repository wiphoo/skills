---
name: dev-lifecycle
description: Use when managing the full development lifecycle as an agent — starting a task from a GitHub issue or Jira ticket, handling PR review feedback in a conversation, or updating a work item after a merge.
---

# Dev Lifecycle — Umbrella Skill

Orchestrates the full development lifecycle across three domains:
- **Task Management** — task-coding workflow for GitHub/Jira tasks
- **PR Feedback** — PR review feedback handling (human or codex)
- **Post-Merge** — post-merge updates (Jira/PR status transitions)

## Tool Contracts

| Provider | Tool | Required Env Vars |
|----------|------|-------------------|
| GitHub | `gh` CLI / `gh api` | `GH_TOKEN` or `gh auth login` |
| Jira | `curl` REST | `JIRA_BASE_URL`, `JIRA_API_TOKEN`, `JIRA_USER_EMAIL` |

## Subcommands (exact keywords required)

| Subcommand | Required Arguments | Description |
|------------|---------------------|-------------|
| `dev-lifecycle task <provider>` | `provider` (github \| jira) | Task coding workflow |
| `dev-lifecycle pr-feedback <human\|codex>` | `human` or `codex` | PR review feedback |
| `dev-lifecycle post-merge <provider>` | `provider` (github \| jira) | Post-merge update |

**Routing rules:**
- Subcommand must match exactly (`task`, `pr-feedback`, `post-merge`)
- Missing provider raises an error
- Unknown subcommand raises an error

---

## 1. Task Subcommand: `dev-lifecycle task <provider>`

### Purpose
Execute the complete task-coding workflow for GitHub or Jira issues.

### Steps

#### Step 1: Inspect
```bash
# GitHub
gh issue view <issue-number>

# Jira
curl -s --fail-with-body -u "$JIRA_USER_EMAIL:$JIRA_API_TOKEN" \
  -H "Accept: application/json" \
  "$JIRA_BASE_URL/rest/api/3/issue/<issue-key>"
```

#### Step 2: Confirm
Read title, status, assignee, acceptance criteria. If not actionable, document gap and stop.

#### Step 3: Worktree
```bash
git worktree add ../<worktree-name> -b <branch-name> <base-branch> && cd ../<worktree-name> \
  || { echo "❌ Could not create and enter the task worktree"; exit 1; }
```
Run every following step (plan, implement, commit, `gh pr create`) from inside this worktree.
Branch naming: `<work-item-id>/<short-description>` (lowercase hyphens)

#### Step 4: Plan
Invoke `writing-plans` skill to create implementation plan:
```bash
# Plan parameters
phase: "task"
provider: "<github|jira>"
steps: ["inspect", "confirm", "worktree", "plan", "implement", "pr", "link", "cleanup"]
```

#### Step 5: Implement
Execute plan via `subagent-driven-development` skill.

#### Step 6: Create PR
```bash
gh pr create --title "<title>" --body "<body>" --base <base-branch>
```

#### Step 7: Link to Tracker
```bash
# GitHub
gh issue comment <issue-number> --body "PR opened: <pr-url>" \
  || { echo "❌ Could not comment on the issue"; exit 1; }   # no precreated label needed

# Jira
# Jira v3 comment bodies must be Atlassian Document Format (ADF)
set -o pipefail   # a jq failure or an HTTP error from curl must fail the whole pipeline
jq -n --arg t "PR opened: <pr-url>" \
  '{body:{type:"doc",version:1,content:[{type:"paragraph",content:[{type:"text",text:$t}]}]}}' \
| curl -s --fail-with-body -X POST "$JIRA_BASE_URL/rest/api/3/issue/<issue-key>/comment" \
  -u "$JIRA_USER_EMAIL:$JIRA_API_TOKEN" \
  -H "Content-Type: application/json" -d @- \
  || { echo "❌ Could not add the Jira comment"; exit 1; }
```

#### Step 8: Cleanup
```bash
# Run from inside the task worktree: go back to the main checkout, then remove it
WORKTREE=$(git rev-parse --show-toplevel)
cd "$(git worktree list --porcelain | sed -n '1s/^worktree //p')" && git worktree remove "$WORKTREE"
```

---

## 2. PR-Feedback Subcommand: `dev-lifecycle pr-feedback <human|codex>`

### Purpose
Fetch unresolved PR review threads, classify each, apply fixes or push back, reply to correct thread, and resolve.

### Steps

#### Step 1: Fetch Unresolved Threads
```bash
# Review threads exist only in GraphQL (no REST route); --paginate follows pageInfo/$endCursor
gh api graphql --paginate -f query='
query($o:String!,$r:String!,$n:Int!,$endCursor:String){repository(owner:$o,name:$r){pullRequest(number:$n){
  reviewThreads(first:100,after:$endCursor){pageInfo{hasNextPage endCursor}
    nodes{id isResolved root:comments(first:1){nodes{databaseId body path line author{login}}} latest:comments(last:1){nodes{databaseId createdAt body author{login}}}}}}}}' \
  -f o={owner} -f r={repo} -F n={number} \
  --jq '.data.repository.pullRequest.reviewThreads.nodes[] | select(.isResolved | not)'
```
Record for each: `thread_id` (GraphQL node id), `path`, `line`, `comment_id` (`databaseId`), `body`, `author`.

#### Step 2: For Each Thread — Read Context
```bash
# Read file at comment location
cat <path> | head -n $((line + 10)) | tail -n 20
```

#### Step 3: Classify
Classify feedback as **apply** or **pushback**:
- **apply** — correctness / security / behavior / bug / typo / missing test
- **pushback** — style preference / out of scope / design disagreement (with evidence)

#### Step 4: Fix & Reply to SAME Thread
```bash
# Apply smallest correct change, add/update tests, run checks, commit

# Reply to thread (CRITICAL: reply on the thread's original comment_id)
gh api -X POST "/repos/{owner}/{repo}/pulls/{number}/comments/<comment_id>/replies" \
  -f body="Fixed: <what changed>; tests pass (<results>)" \
  || { echo "❌ Reply failed; leave the thread unresolved"; exit 1; }
```
**Key requirement:** Reply must target the exact comment ID from the thread.

#### Step 5: Resolve Thread
```bash
gh api graphql -f query='
mutation($id:ID!){resolveReviewThread(input:{threadId:$id}){thread{isResolved}}}' \
  -f id=<thread_id>
```
Leave unresolved if check fails or pushback.

---

## 3. Post-Merge Subcommand: `dev-lifecycle post-merge <provider>`

### Purpose
After a PR is merged, update linked work item and sync local branch.

### Steps

#### Step 1: Confirm Merge
```bash
gh pr view <number> --json mergedAt,mergeCommit,baseRefName
```
Continue only if `mergedAt` is non-null and `mergeCommit` present. Use actual `baseRefName`.

#### Step 2: Detect Issue
```bash
# GitHub: prefer closing references, else every distinct match in title/body; stop unless exactly one
gh pr view <number> --json closingIssuesReferences --jq '.closingIssuesReferences[] | "\(.repository.owner.login)/\(.repository.name)#\(.number)"'
gh pr view <number> --json headRefName,title,body --jq '[.headRefName, .title, .body] | map(. // "") | join(" ")' \
  | grep -oE '(([[:alnum:]_.-]+/[[:alnum:]_.-]+)?#[0-9]+|[A-Z][A-Z0-9]+-[0-9]+|https://github\.com/[^/ ]+/[^/ ]+/issues/[0-9]+)' | sort -u
# (a full issue URL is the same issue as owner/repo#N: normalise it before comparing candidates)

# A reference like owner/repo#42 keeps its own repository; a bare #42 belongs to the PR's repository.
# Use it on EVERY gh issue command in steps 3-4 (without --repo, gh targets the current checkout's repo)
ISSUE_REPO="<owner/repo of the chosen reference, else the PR's owner/repo>"

# Jira: same pattern match from title/body/branch
```

#### Step 3: Update Comments
```bash
# GitHub
gh issue comment <issue-number> --repo "$ISSUE_REPO" --body "PR merged: <url>\nMerge commit: <sha>\nBase branch: <branch>" \
  || { echo "❌ Could not comment on the issue; not transitioning or syncing"; exit 1; }

# Jira
set -o pipefail   # a jq failure or an HTTP error from curl must fail the whole pipeline
jq -n --arg t "PR merged: <url> | Merge commit: <sha> | Base branch: <branch>" \
  '{body:{type:"doc",version:1,content:[{type:"paragraph",content:[{type:"text",text:$t}]}]}}' \
| curl -s --fail-with-body -X POST "$JIRA_BASE_URL/rest/api/3/issue/<issue-key>/comment" \
  -u "$JIRA_USER_EMAIL:$JIRA_API_TOKEN" \
  -H "Content-Type: application/json" -d @- \
  || { echo "❌ Could not add the Jira comment; not transitioning or syncing"; exit 1; }
```

#### Step 4: Transition Status
```bash
# GitHub (via label)
gh issue edit <issue-number> --repo "$ISSUE_REPO" --add-label "<target-status>" \
  || { echo "❌ Could not apply the status label"; exit 1; }

# Jira (via transition ID)
# The transitions endpoint takes a transition ID (not a status ID): list the issue's transitions and match by name
# Test the lookup's own status: `curl | jq` would report jq's (success) status and hide an HTTP error
TRANSITIONS=$(curl -s --fail-with-body "$JIRA_BASE_URL/rest/api/3/issue/$ISSUE_KEY/transitions" \
  -u "$JIRA_USER_EMAIL:$JIRA_API_TOKEN" -H "Accept: application/json") \
  || { echo "❌ Could not list Jira transitions for $ISSUE_KEY"; exit 1; }
# --arg passes the name as data (quotes/backslashes cannot break the jq program); a jq failure must stop the run
TRANSITION_ID=$(echo "$TRANSITIONS" | jq -r --arg s "<target-status>" '.transitions[] | select(.name == $s) | .id') \
  || { echo "❌ Could not parse Jira transitions for $ISSUE_KEY"; exit 1; }
if [ -n "$TRANSITION_ID" ]; then
  curl -s --fail-with-body -X POST "$JIRA_BASE_URL/rest/api/3/issue/$ISSUE_KEY/transitions" \
    -u "$JIRA_USER_EMAIL:$JIRA_API_TOKEN" \
    -H "Content-Type: application/json" \
    -d "{\"transition\": {\"id\": \"$TRANSITION_ID\"}}" \
    || { echo "❌ Jira rejected the transition"; exit 1; }
fi
```

#### Step 5: Sync Local Branch
Follow step 5 of `extensions/post-merge-update`, which verifies the checkout and the remote before pulling with `--ff-only`.
Stop if worktree dirty, branch unavailable, or pull cannot fast-forward.

---

## Delegation Map

| Subcommand | Provider | Delegates To |
|------------|----------|--------------|
| `task` | github | `base/task-coding` + `writing-plans` + `subagent-driven-development` |
| `task` | jira | `extensions/jira/jira-task-coding` + `writing-plans` + `subagent-driven-development` |
| `pr-feedback` | human | `extensions/github/address-pr-feedback` |
| `pr-feedback` | codex | `extensions/codex/iterate-codex-feedback` |
| `post-merge` | github | `base/post-merge-update` |
| `post-merge` | jira | `extensions/post-merge-update` |

---

## Checklist
```text
[ ] Subcommand matches exactly (task / pr-feedback / post-merge)
[ ] Provider argument provided and valid
[ ] Required tools available (gh / curl + Jira env vars)
[ ] Worktree created and cleaned up (task subcommand)
[ ] Plan generated via writing-plans (task subcommand)
[ ] Plan executed via subagent-driven-development (task subcommand)
[ ] PR created with correct base branch (task subcommand)
[ ] Thread replies post to /comments/<comment_id>/replies (pr-feedback)
[ ] Threads resolved only when fully addressed (pr-feedback)
[ ] Merge confirmed before post-merge actions (post-merge)
[ ] Issue detected from PR metadata (post-merge)
[ ] Comments added to tracker (post-merge)
[ ] Status transitioned correctly (post-merge)
[ ] Local branch synced with --ff-only (post-merge)
```

## License
MIT License (see `skills/LICENSE`)
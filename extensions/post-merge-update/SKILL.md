---
name: post-merge-update-generic
description: After a pull request or merge request is merged, update its linked Jira or GitHub issue, then synchronize the local base branch. Uses `gh` for GitHub PR/MR and `curl` for Jira REST API. No MCP required.
---
# Post-Merge Work-Item Update (generic)

Supports **Jira** and **GitHub Issues**. Use `gh` for GitHub PR/MR metadata and `curl` for Jira updates.

## Quick start

Provide the merged PR/MR and desired target status when known:

```text
PR/MR: <provider, repository, and number or URL>
Target status: <optional Jira status name or GitHub label/field>
Work item: <optional Jira key PROJ-123, GitHub issue #123, or URL>
```

## Prerequisites

For Jira updates:

```bash
export JIRA_BASE_URL="https://your-domain.atlassian.net"
export JIRA_API_TOKEN="your-personal-api-token"
export JIRA_USER_EMAIL="your-email@example.com"
```

Ensure `gh` is authenticated for GitHub operations.

## Workflow

### 1. Resolve the merge request

Use `gh` to read merged PR/MR metadata. Extract merge commit, base branch, title, body, and any linked issue references.

```bash
# A bare number resolves in the CURRENT checkout. When the quick start gave a repository (or the PR URL),
# keep it and pass it to every `gh pr view` below so an unrelated same-number PR is never read.
PR_REPO_ARGS=()   # e.g. PR_REPO_ARGS=(--repo owner/repo)
gh pr view <number> "${PR_REPO_ARGS[@]}" --json state,mergedAt,mergeCommit,baseRefName,title,body,url,headRefName
```

If using a non-GitHub provider, use its CLI or REST API. Stop if not merged.

### 2. Validate the merge

Continue only when `mergedAt` is non-null and a `mergeCommit` is present. Use the actual base branch (`baseRefName`) from the PR/MR; never assume `main`.

```bash
MERGED_AT=$(gh pr view <number> "${PR_REPO_ARGS[@]}" --json mergedAt --jq '.mergedAt // empty')
if [[ -z "$MERGED_AT" ]]; then
  echo "❌ PR is not merged. Abort."
  exit 1
fi
```

### 3. Resolve the work item and source

Determine the tracker and identifier in order:

1. Explicitly supplied URL/identifier
2. Linked issue in PR title/body (`PROJ-123` for Jira, `#123` for GitHub)
3. Reference in branch name, title, body, or commit message

Detect source:

- Jira: matches `[A-Z][A-Z0-9]+-[0-9]+`
- GitHub Issues: matches `#123` or issue URL

If ambiguous, ask rather than guess. Prefer GitHub's closing references; otherwise collect every distinct match and stop unless exactly one remains (a PR saying `Related #10 … Fixes #20` must not silently pick `#10`):

```bash
# 1. An explicitly supplied work item (quick start `Work item:`) always wins over inference.
#    WORK_ITEM may be PROJ-123, #42, owner/repo#42, a GitHub issue URL, or a Jira /browse/ URL.
# The PR URL gives the host (github.com or GitHub Enterprise) and the repository a bare #42 belongs to
PR_URL=$(gh pr view <number> "${PR_REPO_ARGS[@]}" --json url --jq .url) \
  || { echo "❌ Could not read the PR URL"; exit 1; }
PR_HOST=$(echo "$PR_URL" | sed -E 's|^https://([^/]+)/.*|\1|')
PR_REPO=$(echo "$PR_URL" | sed -E 's|^https://[^/]+/([^/]+/[^/]+)/pull/.*|\1|')
if [[ -n "${WORK_ITEM:-}" ]]; then
  case "$WORK_ITEM" in
    "https://$PR_HOST/"*/issues/*) ISSUE_REF=$(echo "$WORK_ITEM" | sed -E 's|https://[^/]+/([^/]+/[^/]+)/issues/([0-9]+).*|\1#\2|') ;;
    */browse/*)                    ISSUE_REF=$(echo "$WORK_ITEM" | sed -E 's|.*/browse/([A-Z][A-Z0-9]+-[0-9]+).*|\1|') ;;
    *)                             ISSUE_REF="$WORK_ITEM" ;;
  esac
else
  # 2. Otherwise infer it from the PR: closing references first, then every distinct match
  CLOSING=$(gh pr view <number> "${PR_REPO_ARGS[@]}" --json closingIssuesReferences --jq '.closingIssuesReferences[] | "\(.repository.owner.login)/\(.repository.name)#\(.number)"') \
    || { echo "❌ Could not read closing issue references; not falling back to title/body"; exit 1; }
  # Branch name, title and body are all searched (a Jira key may appear only in the branch), and full
  # issue URLs are normalised to owner/repo#N so the referenced repository is kept
  TEXT=$(gh pr view <number> "${PR_REPO_ARGS[@]}" --json headRefName,title,body --jq '[.headRefName, .title, .body] | map(. // "") | join(" ")') \
    || { echo "❌ Could not read PR title/body"; exit 1; }
  # A bare #42 is rewritten to $PR_REPO#42 so it matches the same issue written as a URL
  CANDIDATES=${CLOSING:-$( {
      echo "$TEXT" | grep -oE "https://${PR_HOST//./\\.}/[^/ ]+/[^/ ]+/issues/[0-9]+" \
        | sed -E 's|https://[^/]+/([^/]+/[^/]+)/issues/([0-9]+)|\1#\2|'
      echo "$TEXT" | grep -oE '([A-Z][A-Z0-9]+-[0-9]+|([[:alnum:]_.-]+/[[:alnum:]_.-]+)?#[0-9]+)' \
        | sed "s|^#|$PR_REPO#|"
    } | sort -uf)}
  if [[ $(echo "$CANDIDATES" | grep -c .) -ne 1 ]]; then
    echo "❌ Ambiguous or missing work item (candidates: ${CANDIDATES:-none}). Ask the user."; exit 1
  fi
  ISSUE_REF="$CANDIDATES"
fi
# A reference like owner/repo#42 keeps its own repository; a bare #42 belongs to the PR's repository
if [[ "$ISSUE_REF" == */*#* ]]; then ISSUE_REPO="${ISSUE_REF%%#*}"; else ISSUE_REPO="$PR_REPO"; fi
# Jira step 4.1 uses JIRA_ISSUE, so set it whenever the resolved reference is a Jira key
if [[ "$ISSUE_REF" =~ ^[A-Z][A-Z0-9]+-[0-9]+$ ]]; then JIRA_ISSUE="$ISSUE_REF"; fi
```

### 4. Update the source record

#### 4.1 Jira update (curl)

Add comment (Jira v3 requires an ADF body and the singular `/comment` resource):

```bash
COMMENT_JSON=$(jq -n --arg t "PR merged: <URL> | Merge commit: <COMMIT> | Base branch: <BASE_BRANCH>" \
  '{body:{type:"doc",version:1,content:[{type:"paragraph",content:[{type:"text",text:$t}]}]}}')
curl -s --fail-with-body -X POST "$JIRA_BASE_URL/rest/api/3/issue/$JIRA_ISSUE/comment" \
  -u "$JIRA_USER_EMAIL:$JIRA_API_TOKEN" \
  -H "Content-Type: application/json" -d "$COMMENT_JSON" \
  || { echo "❌ Could not add Jira comment to $JIRA_ISSUE"; exit 1; }
```

Transition status only if a target was supplied (`TARGET_STATUS` non-empty) — a comment-only update must not call the transitions endpoint:

```bash
if [[ -n "$TARGET_STATUS" ]]; then
  # The transitions endpoint takes a transition ID, not a status ID
  TRANSITIONS=$(curl -s --fail-with-body "$JIRA_BASE_URL/rest/api/3/issue/$JIRA_ISSUE/transitions" \
    -u "$JIRA_USER_EMAIL:$JIRA_API_TOKEN" -H "Accept: application/json") \
    || { echo "❌ Could not list Jira transitions for $JIRA_ISSUE"; exit 1; }  # a failed lookup must not look like 'status not found'
  # --arg passes the name as data, so quotes or backslashes in it cannot break the jq program; a jq failure stops the run
  TRANSITION_ID=$(echo "$TRANSITIONS" | jq -r --arg s "$TARGET_STATUS" '.transitions[] | select(.name == $s) | .id') \
    || { echo "❌ Could not parse Jira transitions for $JIRA_ISSUE"; exit 1; }
  if [[ -n "$TRANSITION_ID" ]]; then
    # Bash does not stop on curl's error 22 (--fail-with-body); test its status before reporting success
    if curl -s --fail-with-body -X POST "$JIRA_BASE_URL/rest/api/3/issue/$JIRA_ISSUE/transitions" \
      -u "$JIRA_USER_EMAIL:$JIRA_API_TOKEN" \
      -H "Content-Type: application/json" \
      -d "{\"transition\": {\"id\": \"$TRANSITION_ID\"}}"; then
      echo "✅ Issue $JIRA_ISSUE transitioned to $TARGET_STATUS"
    else
      echo "❌ Jira rejected the transition to $TARGET_STATUS"; exit 1
    fi
  else
    echo "⚠️ Target status \"$TARGET_STATUS\" not found."
  fi
fi
```

#### 4.2 GitHub Issues update (gh)

The issue may live in a different repository than the current checkout. Choose `ISSUE_REPO` once and pass it on every issue command: the repository from an explicit issue URL or `owner/repo#N` when one was supplied (never replace it with the PR's repository), otherwise the PR's repository resolved in step 1:

```bash
# ISSUE_REPO was set in step 3: the repo of an owner/repo#N reference or explicit issue URL, else the PR's repo
# A heredoc posts real newlines; "\n" inside a quoted --body is posted literally. A failure stops before label/branch sync.
gh issue comment <issue_number> --repo "$ISSUE_REPO" --body-file - <<EOF || { echo "❌ Could not add GitHub comment to $ISSUE_REPO#<issue_number>"; exit 1; }
PR merged: <URL>
Merge commit: <COMMIT>
Base branch: <BASE_BRANCH>
EOF
```

Update status via label or field (if using GitHub Projects):

```bash
if [[ -n "$TARGET_STATUS" ]]; then
  gh issue edit <issue_number> --repo "$ISSUE_REPO" --add-label "$TARGET_STATUS" \
    || { echo "❌ Could not apply status $TARGET_STATUS to $ISSUE_REPO#<issue_number>"; exit 1; }
fi
```

If the source supports comments but not status transitions, add the comment and report the limitation.

### 5. Synchronize the local repository

Only synchronize when the current checkout IS the PR's repository. With a PR from another repository (`PR_REPO_ARGS`), `git switch`/`git pull` would touch an unrelated repository's same-named branch:

```bash
PR_REPO=$(gh pr view <number> "${PR_REPO_ARGS[@]}" --json url --jq '.url | capture("^https://[^/]+/(?<r>[^/]+/[^/]+)/pull").r') \
  || { echo "❌ Could not resolve the PR repository"; exit 1; }
LOCAL_REPO=$(gh repo view --json nameWithOwner --jq .nameWithOwner) \
  || { echo "❌ Could not resolve the current checkout's repository"; exit 1; }
if [[ "${PR_REPO,,}" == "${LOCAL_REPO,,}" ]]; then
  [[ -z "$(git status --porcelain)" ]] || { echo "❌ Dirty worktree (incl. untracked files) — not switching branches"; exit 1; }  # git switch would carry local edits onto the base branch
  # A bare `git pull` follows the branch's configured upstream, which may be a mirror or fork. Pull from a
  # remote whose URL is verified to be the PR repository instead.
  PR_HOST=$(gh pr view <number> "${PR_REPO_ARGS[@]}" --json url --jq '.url | capture("^https://(?<h>[^/]+)/").h') \
    || { echo "❌ Could not resolve the PR host"; exit 1; }
  SYNC_REMOTE=""
  for R in $(git remote); do
    U=$(git remote get-url "$R")
    # owner/repo alone is not enough: a mirror on another host can have the same path
    N=$(echo "$U" | sed -E 's#^https://[^/@]+@#https://#')  # drop user@ only before the host, never an @ in the path
    case "$N" in
      "https://$PR_HOST/"*|"ssh://git@$PR_HOST/"*|"git@$PR_HOST:"*) ;;
      *) continue ;;
    esac
    S=$(echo "$U" | sed -E 's#(\.git)?/?$##; s#^.*[:/]([^/:]+/[^/]+)$#\1#')
    [[ "${S,,}" == "${PR_REPO,,}" ]] && { SYNC_REMOTE="$R"; break; }
  done
  [[ -n "$SYNC_REMOTE" ]] || { echo "❌ No remote points to $PR_REPO — not syncing"; exit 1; }
  git switch <base-branch> && git pull --ff-only "$SYNC_REMOTE" <base-branch> \
    || { echo "❌ Could not sync <base-branch> from $SYNC_REMOTE"; exit 1; }
else
  echo "⚠️ Checkout is $LOCAL_REPO, not $PR_REPO — skipping local sync; run it from a $PR_REPO checkout."
fi
```

If the worktree is dirty, the branch is unavailable, or the pull cannot fast-forward, stop and report the condition without resetting or overwriting local work.

## Completion Report

Report:
- PR/MR and confirmed merge state
- Tracker source and canonical identifier
- Jira comment/transition result or GitHub comment/label result
- Base branch synchronization result
- Any unresolved ambiguity or follow-up required

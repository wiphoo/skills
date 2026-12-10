---
name: init-shared-agent-context
description: Initialize repository-level shared AI agent instructions by creating a canonical AGENTS.md and symlinking tool-specific files for Codex, Claude, Gemini, OpenCode, and similar coding agents.
---

# Skill: Initialize Shared Repository Agent Context

## Purpose

Initialize a repository-level shared AI agent instruction file.

This skill creates a canonical `AGENTS.md` file and makes tool-specific agent files symlink to it, so Claude, Codex, OpenCode, Gemini, and other coding agents all read the same project instructions.

This avoids duplicated, stale, or conflicting agent guidance.

---

## When to Use

Use this skill when the user asks to:

- initialize AI agent instructions in a repo
- run `/init` for a specific repo or project
- create shared agent instructions
- create `AGENTS.md`
- make `CLAUDE.md`, `GEMINI.md`, `codex.md`, or `opencode.md` point to the same file
- standardize repo-level AI agent context
- prepare a project for Claude, Codex, OpenCode, Gemini, Cursor, or similar tools

Example user requests:

```text
run /init for this repo
init shared agent context
create AGENTS.md and symlink claude.md
setup agent instructions for this project
make Claude, Codex, OpenCode, and Gemini share the same agent file
```

---

## Canonical Convention

The canonical file must be:

```text
AGENTS.md
```

Tool-specific files must be symbolic links to `AGENTS.md`.

```text
CLAUDE.md    -> AGENTS.md
GEMINI.md    -> AGENTS.md
codex.md     -> AGENTS.md
opencode.md  -> AGENTS.md
```

Do not copy `AGENTS.md` into tool-specific files.

Always use `ln`.

---

## Rules

1. Use `AGENTS.md` as the single source of truth.
2. Use symbolic links for tool-specific agent files.
3. Do not use `cp` as a fallback.
4. Do not overwrite existing useful instructions without preserving them.
5. If an existing agent file contains useful content, move or merge that content into `AGENTS.md` first.
6. If a symlink cannot be created, stop and report the issue.
7. Keep the generated instructions specific to the current repository.
8. Inspect real project files before finalizing `AGENTS.md`.
9. Prefer concise, actionable instructions over generic text.

---

## Procedure

### 1. Go to Repository Root

Run:

```bash
git rev-parse --show-toplevel
```

Then move to the repository root:

```bash
cd "$(git rev-parse --show-toplevel)"
```

If the directory is not a Git repository, use the current directory only if the user clearly intends it to be the project root.

---

### 2. Inspect Existing Agent Files

Search for existing agent instruction files:

```bash
find . -maxdepth 2 \( \
  -iname "AGENTS.md" -o \
  -iname "AGENT.md" -o \
  -iname "CLAUDE.md" -o \
  -iname "GEMINI.md" -o \
  -iname "codex.md" -o \
  -iname "opencode.md" -o \
  -iname ".cursorrules" -o \
  -iname "cursor.md" \
\) -print
```

Read existing files before modifying them.

If useful content exists, merge it into `AGENTS.md`.

---

### 3. Inspect Project Structure

Inspect common project files to infer stack, commands, and conventions:

```bash
ls -la
find . -maxdepth 2 \( \
  -name "package.json" -o \
  -name "pnpm-lock.yaml" -o \
  -name "yarn.lock" -o \
  -name "package-lock.json" -o \
  -name "pyproject.toml" -o \
  -name "requirements.txt" -o \
  -name "uv.lock" -o \
  -name "go.mod" -o \
  -name "Cargo.toml" -o \
  -name "pom.xml" -o \
  -name "build.gradle" -o \
  -name "settings.gradle" -o \
  -name "Dockerfile" -o \
  -name "docker-compose.yml" -o \
  -name "compose.yml" -o \
  -name "Makefile" -o \
  -name "Taskfile.yml" -o \
  -name "README.md" \
\) -print
```

Also inspect CI files if present:

```bash
find .github .gitlab .circleci -maxdepth 3 -type f 2>/dev/null || true
```

Use these files to make `AGENTS.md` repo-specific.

---

### 4. Create or Update `AGENTS.md`

Create `AGENTS.md` if it does not exist.

If it already exists, update it carefully without deleting useful content.

Minimum required structure:

```markdown
# Repository Agent Instructions

## Project Overview

TODO: Describe what this repository does and who it serves.

## Tech Stack

TODO: List the main language, framework, package manager, runtime, testing tools, and deployment approach.

## Repository Structure

TODO: Describe important directories and files.

## Agent Operating Rules

Agents working in this repository must:

1. Read this file before making changes.
2. Understand the current task before editing code.
3. Inspect related files before proposing a solution.
4. Prefer small, focused changes.
5. Keep implementation and tests aligned.
6. Update documentation when behavior changes.
7. Do not introduce unrelated refactors.
8. Do not remove existing functionality unless explicitly requested.
9. Run relevant checks before declaring completion.
10. Report clearly what changed, what was tested, and what remains.

## Development Workflow

For each task:

1. Read the issue, ticket, or user request.
2. Identify affected files and modules.
3. Create a short implementation plan.
4. Make the smallest safe change.
5. Add or update tests.
6. Run formatting, linting, type checks, and tests where available.
7. Summarize the result.

## Branch Rules

Use focused branches.

Recommended format:

```text
<type>/<issue-key>-short-description
```

Examples:

```text
feat/ABC-123-admin-login
fix/ABC-124-job-scheduling
chore/ABC-125-cache-cleanup
```

## Commit Rules

Use clear, scoped commit messages.

Examples:

```text
fix(auth): isolate api v2 login context
feat(admin): add login validation state
chore(infra): document job scheduling
```

## Testing Requirements

Run the most relevant checks for this repository.

Common examples:

```bash
npm test
npm run lint
npm run typecheck
pnpm test
pnpm lint
pytest
ruff check .
terraform fmt -check
terraform validate
tofu fmt -check
tofu validate
```

If a check cannot be run, explain why.

## Code Quality Rules

- Keep code readable and maintainable.
- Prefer explicit names over clever abstractions.
- Avoid large rewrites unless required.
- Keep public APIs backward compatible unless the task says otherwise.
- Validate inputs at boundaries.
- Handle errors intentionally.
- Keep secrets out of source control.

## Documentation Rules

Update documentation when changing:

- setup steps
- commands
- environment variables
- API behavior
- deployment behavior
- infrastructure assumptions
- agent workflow

## Security Rules

Agents must not:

- commit secrets, tokens, private keys, or credentials
- expose internal infrastructure unnecessarily
- weaken authentication or authorization
- disable security checks without explicit approval
- add dependencies without checking purpose and risk

## Task Management Rules

When working from Jira, Linear, GitHub Issues, or another task system:

1. Keep the task status aligned with reality.
2. Update the task with the current plan before major implementation.
3. Add a final summary after implementation.
4. Mention tests performed.
5. Move the task only to the correct next status.

Standard task states:

```text
Backlog
Blocked
Ready
In Progress
In Review
Validation
Done
Cancelled
```

Do not mark a task as Done unless the implementation has been merged, released, or explicitly accepted according to the team workflow.

## Pull Request Rules

PR descriptions should include:

```markdown
## Summary

- What changed
- Why it changed

## Tests

- [ ] Unit tests
- [ ] Integration tests
- [ ] Lint/typecheck
- [ ] Manual verification

## Notes

Mention risks, follow-ups, skipped checks, or known limitations.
```

## Agent File Policy

This file is the canonical instruction source for all coding agents.

Tool-specific files must symlink to this file:

```text
CLAUDE.md    -> AGENTS.md
GEMINI.md    -> AGENTS.md
codex.md     -> AGENTS.md
opencode.md  -> AGENTS.md
```

Do not copy this file into tool-specific files.

Do not maintain separate duplicated instruction files unless a tool absolutely requires a different format.

## Completion Checklist

Before finishing, report:

- Files changed
- Summary of changes
- Tests/checks run
- Checks not run
- Risks or follow-up work
```

---

### 5. Preserve Existing Tool-Specific Files

Before replacing an existing regular file with a symlink, back it up.

Use timestamped backups:

```bash
mv CLAUDE.md CLAUDE.md.backup.$(date +%Y%m%d%H%M%S)
```

Only back up regular files.

Do not back up existing symlinks unless their target is wrong.

---

### 6. Create Symlinks

Create or update symlinks:

```bash
ln -sfn AGENTS.md CLAUDE.md
ln -sfn AGENTS.md GEMINI.md
ln -sfn AGENTS.md codex.md
ln -sfn AGENTS.md opencode.md
```

Do not use `cp`.

---

### 7. Verify Symlinks

Run:

```bash
ls -la AGENTS.md CLAUDE.md GEMINI.md codex.md opencode.md
```

Expected result:

```text
CLAUDE.md -> AGENTS.md
GEMINI.md -> AGENTS.md
codex.md -> AGENTS.md
opencode.md -> AGENTS.md
```

Also verify with:

```bash
test -L CLAUDE.md
test -L GEMINI.md
test -L codex.md
test -L opencode.md
```

---

## Recommended Implementation Script

Create:

```text
scripts/init-agent-context.sh
```

With:

```bash
#!/usr/bin/env bash
set -euo pipefail

ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
cd "$ROOT"

CANONICAL="AGENTS.md"

echo "Initializing shared repository agent context in: $ROOT"

mkdir -p scripts

# An existing AGENTS.md symlink (e.g. -> CLAUDE.md) would become circular once its target is relinked:
# turn it into a regular file holding the same content first.
if [[ -L "$CANONICAL" ]]; then
  if [[ -e "$CANONICAL" ]]; then
    tmp="$(mktemp)"
    cat "$CANONICAL" > "$tmp"
    chmod 644 "$tmp"
    mv "$tmp" "$CANONICAL"
  else
    rm "$CANONICAL"
  fi
fi

if [[ ! -f "$CANONICAL" ]]; then
  cat > "$CANONICAL" <<'EOF'
# Repository Agent Instructions

## Project Overview

TODO: Describe what this repository does and who it serves.

## Tech Stack

TODO: List the main language, framework, package manager, runtime, testing tools, and deployment approach.

## Repository Structure

TODO: Describe important directories and files.

## Agent Operating Rules

Agents working in this repository must:

1. Read this file before making changes.
2. Understand the current task before editing code.
3. Inspect related files before proposing a solution.
4. Prefer small, focused changes.
5. Keep implementation and tests aligned.
6. Update documentation when behavior changes.
7. Do not introduce unrelated refactors.
8. Do not remove existing functionality unless explicitly requested.
9. Run relevant checks before declaring completion.
10. Report clearly what changed, what was tested, and what remains.

## Development Workflow

For each task:

1. Read the issue, ticket, or user request.
2. Identify affected files and modules.
3. Create a short implementation plan.
4. Make the smallest safe change.
5. Add or update tests.
6. Run formatting, linting, type checks, and tests where available.
7. Summarize the result.

## Branch Rules

Use focused branches.

Recommended format:

```text
<type>/<issue-key>-short-description
```

Examples:

```text
feat/ABC-123-admin-login
fix/ABC-124-job-scheduling
chore/ABC-125-cache-cleanup
```

## Commit Rules

Use clear, scoped commit messages.

Examples:

```text
fix(auth): isolate api v2 login context
feat(admin): add login validation state
chore(infra): document job scheduling
```

## Testing Requirements

Run the most relevant checks for this repository.

Common examples:

```bash
npm test
npm run lint
npm run typecheck
pnpm test
pnpm lint
pytest
ruff check .
terraform fmt -check
terraform validate
tofu fmt -check
tofu validate
```

If a check cannot be run, explain why.

## Code Quality Rules

- Keep code readable and maintainable.
- Prefer explicit names over clever abstractions.
- Avoid large rewrites unless required.
- Keep public APIs backward compatible unless the task says otherwise.
- Validate inputs at boundaries.
- Handle errors intentionally.
- Keep secrets out of source control.

## Documentation Rules

Update documentation when changing:

- setup steps
- commands
- environment variables
- API behavior
- deployment behavior
- infrastructure assumptions
- agent workflow

## Security Rules

Agents must not:

- commit secrets, tokens, private keys, or credentials
- expose internal infrastructure unnecessarily
- weaken authentication or authorization
- disable security checks without explicit approval
- add dependencies without checking purpose and risk

## Task Management Rules

When working from Jira, Linear, GitHub Issues, or another task system:

1. Keep the task status aligned with reality.
2. Update the task with the current plan before major implementation.
3. Add a final summary after implementation.
4. Mention tests performed.
5. Move the task only to the correct next status.

Standard task states:

```text
Backlog
Blocked
Ready
In Progress
In Review
Validation
Done
Cancelled
```

Do not mark a task as Done unless the implementation has been merged, released, or explicitly accepted according to the team workflow.

## Pull Request Rules

PR descriptions should include:

```markdown
## Summary

- What changed
- Why it changed

## Tests

- [ ] Unit tests
- [ ] Integration tests
- [ ] Lint/typecheck
- [ ] Manual verification

## Notes

Mention risks, follow-ups, skipped checks, or known limitations.
```

## Agent File Policy

This file is the canonical instruction source for all coding agents.

Tool-specific files must symlink to this file:

```text
CLAUDE.md    -> AGENTS.md
GEMINI.md    -> AGENTS.md
codex.md     -> AGENTS.md
opencode.md  -> AGENTS.md
```

Do not copy this file into tool-specific files.

Do not maintain separate duplicated instruction files unless a tool absolutely requires a different format.

## Completion Checklist

Before finishing, report:

- Files changed
- Summary of changes
- Tests/checks run
- Checks not run
- Risks or follow-up work
EOF

  echo "Created $CANONICAL"
else
  echo "$CANONICAL already exists; not overwriting."
fi

backup_regular_file() {
  local file="$1"

  if [[ -f "$file" && ! -L "$file" ]]; then
    local backup="${file}.backup.$(date +%Y%m%d%H%M%S)"
    mv "$file" "$backup"
    echo "Backed up existing $file to $backup"
  fi
}

link_agent_file() {
  local file="$1"

  if [[ "$file" == "$CANONICAL" ]]; then
    return
  fi

  backup_regular_file "$file"

  ln -sfn "$CANONICAL" "$file"
  echo "Linked $file -> $CANONICAL"
}

link_agent_file "CLAUDE.md"
link_agent_file "GEMINI.md"
link_agent_file "codex.md"
link_agent_file "opencode.md"

echo
echo "Verifying symlinks..."

test -f "$CANONICAL"
test -L CLAUDE.md
test -L GEMINI.md
test -L codex.md
test -L opencode.md

ls -la "$CANONICAL" CLAUDE.md GEMINI.md codex.md opencode.md

echo
echo "Shared repository agent context initialized successfully."
```

Make it executable:

```bash
chmod +x scripts/init-agent-context.sh
```

Run it:

```bash
./scripts/init-agent-context.sh
```

---

## Expected Final Response

After completing this skill, respond in this format:

```markdown
## Result

Initialized shared repository agent context.

## Files Changed

- `AGENTS.md`
- `CLAUDE.md -> AGENTS.md`
- `GEMINI.md -> AGENTS.md`
- `codex.md -> AGENTS.md`
- `opencode.md -> AGENTS.md`

## Summary

- Created or preserved the canonical `AGENTS.md`.
- Created symbolic links for tool-specific agent files.
- Did not copy `AGENTS.md`.
- Backed up existing regular files before replacing them with symlinks.

## Checks Run

- Verified `AGENTS.md` exists.
- Verified tool-specific files are symlinks.

## Notes

Mention any backup files created, skipped checks, or repo-specific TODOs.
```

---

## Failure Handling

If symlink creation fails, stop and report:

```markdown
## Failed

Could not create symbolic links for agent instruction files.

## Reason

<error output>

## Required Manual Fix

Run from the repository root:

```bash
ln -sfn AGENTS.md CLAUDE.md
ln -sfn AGENTS.md GEMINI.md
ln -sfn AGENTS.md codex.md
ln -sfn AGENTS.md opencode.md
```
```

Do not use `cp` as a fallback.

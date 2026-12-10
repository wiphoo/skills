---
name: trim-pr1-design
description: Design for trimming PR #1 so it can be merged, with follow-ups for later.
---
# Trim PR #1 and merge

**Why:** finish the first PR. Cut what isn't earning its place now, improve later.

**Goal:** PR #1 keeps the Markdown/shell skills and their fixes, without the unused Python.
**Non-goals:** new features, refactoring the remaining skills, fixing code that is being deleted.

## Approaches

- **A (chosen):** delete the Python package and implementation plan. Keeps the umbrella skill. Loses the tested versions of issue detection and branch sync.
- **B:** A plus drop all of `dev-lifecycle/`. Smaller, but delays the new skill.
- **C:** merge as is. Fastest, but dead code lands on `main`.

## Changes

1. Delete `dev-lifecycle/src/`, `dev-lifecycle/pyproject.toml`, `dev-lifecycle/IMPLEMENTATION-PLAN.md`.
2. Remove the note in `dev-lifecycle/README.md` that points to `src/dev_lifecycle/`.
3. Keep the `.gitignore` Python entries (harmless).

## Before merge

- Check every unresolved review thread, including those not yet fetched. Threads on deleted files get a "removed in this PR" reply. For the rest, confirm the claimed fix is in the code; fix only real bugs, and move other items to follow-ups.
- Skills validation passes, and no references to deleted files remain.
- Update the PR description to match.
- Pushing, replying on threads and merging each wait for the owner's go-ahead.

## Follow-up issues (later)

- Make the umbrella skill point to the other skills instead of copying their commands.
- Fold `dev-lifecycle/README.md` into `SKILL.md`; they repeat each other.

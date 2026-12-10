#!/usr/bin/env bash
# Checks that base/post-merge-update/SKILL.md carries the postcheck step.
set -u
F="$(cd "$(dirname "$0")/.." && pwd)/base/post-merge-update/SKILL.md"
FAILED=0
need() { if ! eval "$2"; then echo "FAIL: $1"; FAILED=1; fi; }

section=$(awk '/^### [0-9]+\. Postcheck$/{p=1;next} /^### /{p=0} p' "$F")
report=$(awk '/^## Completion Report$/{p=1;next} /^## /{p=0} p' "$F")

need "heading '### N. Postcheck' exists"            "grep -q -E '^### [0-9]+\. Postcheck$' \"$F\""
need "Postcheck comes before 'Resolve the work item'" "awk '/Postcheck\$/{a=NR} /^### .*Resolve the work item/{b=NR} END{exit !(a&&b&&a<b)}' \"$F\""
need "section says 'not read'"                      "printf '%s' \"\$section\" | grep -q 'not read'"
need "section says 'unverified'"                    "printf '%s' \"\$section\" | grep -q -i 'unverified'"
need "section says gh fallback is 'read-only'"      "printf '%s' \"\$section\" | grep -q 'read-only'"
need "failed or unfinished CI holds back the transition" "printf '%s' \"\$section\" | grep -q 'ask before'"
need "existing dirty-worktree stop is kept"        "grep -q 'Dirty worktree' \"$F\""
need "Completion Report lists CI results"           "printf '%s' \"\$report\" | grep -q 'CI'"

if [ "$FAILED" -eq 0 ]; then echo "all passed"; else echo "FAILED"; exit 1; fi

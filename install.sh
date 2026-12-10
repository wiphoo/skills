#!/usr/bin/env bash
# Link every skill folder (a directory holding SKILL.md) in this repo into each harness skills dir.
# Usage: install.sh [--dry-run]
# Env:   SKILLS_REPO (default: this script's dir), SKILLS_TARGETS (colon-separated target dirs)
# Output, one line per action: linked|relinked|ok|skip-real|skip-missing|ignored <name> <target>
# A real directory in a target is never overwritten. Two skills sharing a folder name abort the run
# unless one is listed (repo-relative path, one per line) in .install-ignore.
set -u
REPO=${SKILLS_REPO:-$(cd "$(dirname "$0")" && pwd)}
IFS=: read -r -a TARGETS <<<"${SKILLS_TARGETS:-$HOME/.agents/skills:$HOME/.claude/skills:$HOME/.codex/skills:$HOME/.config/opencode/skills}"
DRY=0; [ "${1:-}" = "--dry-run" ] && DRY=1

ignore=()
[ -f "$REPO/.install-ignore" ] && while IFS= read -r l; do [ -n "$l" ] && ignore+=("$l"); done <"$REPO/.install-ignore"
is_ignored() { local i; for i in "${ignore[@]+"${ignore[@]}"}"; do [ "$i" = "$1" ] && return 0; done; return 1; }

declare -A path_of
names=()
while IFS= read -r rel; do
  rel=${rel#./}; rel=${rel%/SKILL.md}
  if is_ignored "$rel"; then echo "ignored $rel -"; continue; fi
  name=${rel##*/}
  if [ -n "${path_of[$name]+x}" ]; then
    echo "error: two skills named '$name': ${path_of[$name]} and $rel (list one in .install-ignore)" >&2
    exit 1
  fi
  path_of[$name]=$rel; names+=("$name")
done < <(cd "$REPO" && find . -name SKILL.md -not -path './.*' -not -path '*/.*/*' | sort)

for t in "${TARGETS[@]}"; do
  if [ ! -d "$t" ]; then echo "skip-missing - $t"; continue; fi
  for name in "${names[@]+"${names[@]}"}"; do
    src="$REPO/${path_of[$name]}"; dest="$t/$name"
    if [ -L "$dest" ]; then
      cur=$(readlink "$dest"); cur=${cur%/}
      if [ "$cur" = "$src" ]; then echo "ok $name $t"; continue; fi
      action=relinked
    elif [ -e "$dest" ]; then echo "skip-real $name $t"; continue
    else action=linked; fi
    [ "$DRY" -eq 1 ] || ln -sfn "$src" "$dest"
    echo "$action $name $t"
  done
done

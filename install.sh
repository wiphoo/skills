#!/usr/bin/env bash
# Link every skill folder (a directory holding SKILL.md) in this repo into each harness skills dir.
# Usage: install.sh [--dry-run]
# Env:   SKILLS_REPO (default: this script's dir), SKILLS_TARGETS (colon-separated target dirs)
# Output, one line per action: linked|relinked|ok|skip-real|skip-missing|ignored|failed <name> <target>
# Exit: 0 ok, 1 a link could not be made or two skills share a name, 2 bad argument.
# A real directory in a target is never overwritten. Two skills sharing a folder name abort the run
# unless one is listed (repo-relative path, one per line) in .install-ignore.
set -u
REPO=$(cd "${SKILLS_REPO:-$(dirname "$0")}" 2>/dev/null && pwd) || { echo "SKILLS_REPO is not a directory: ${SKILLS_REPO:-$(dirname "$0")}" >&2; exit 1; }
IFS=: read -r -a TARGETS <<<"${SKILLS_TARGETS:-$HOME/.agents/skills:$HOME/.claude/skills:$HOME/.codex/skills:$HOME/.config/opencode/skills}"
DRY=0
case "$*" in
  "") ;;
  "--dry-run") DRY=1 ;;
  *) echo "usage: install.sh [--dry-run]" >&2; exit 2 ;;
esac
rc=0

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
    if [ "$DRY" -eq 0 ] && ! ln -sfn "$src" "$dest" 2>/dev/null; then
      echo "failed $name $t"; rc=1; continue
    fi
    echo "$action $name $t"
  done
done
exit "$rc"

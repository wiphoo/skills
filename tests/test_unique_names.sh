#!/usr/bin/env bash
# No two skills in the repo may declare the same frontmatter `name:` (they would collide in a harness).
# Skills listed in .install-ignore are not installed, so they are skipped.
set -u
cd "$(cd "$(dirname "$0")/.." && pwd)" || exit 1
ign=()
[ -f .install-ignore ] && mapfile -t ign <.install-ignore

dups=$(
  find . -name SKILL.md -not -path './.*' -not -path '*/.*/*' | sed 's#^\./##; s#/SKILL.md$##' | sort |
    while read -r d; do
      skip=0
      for i in "${ign[@]+"${ign[@]}"}"; do [ "$i" = "$d" ] && skip=1; done
      [ "$skip" -eq 1 ] || echo "$(sed -n 's/^name:[[:space:]]*//p' "$d/SKILL.md" | head -1) $d"
    done | awk '{c[$1]++; p[$1]=p[$1] " " $2} END {for (n in c) if (c[n] > 1) print n ":" p[n]}'
)
if [ -n "$dups" ]; then
  echo "FAIL: duplicate skill names:"
  echo "$dups"
  exit 1
fi
echo "all passed"

#!/usr/bin/env bash
# The init script in init-shared-agent-context/SKILL.md must cope with an existing AGENTS.md -> CLAUDE.md symlink.
set -u
HERE=$(cd "$(dirname "$0")/.." && pwd)
DOC="$HERE/base/init-shared-agent-context/SKILL.md"
SB=$(mktemp -d)
s=$(grep -n '^## Recommended Implementation Script' "$DOC" | cut -d: -f1)
a=$(awk -v s="$s" 'NR>s && /^```bash$/ {print NR+1; exit}' "$DOC")
b=$(awk -v a="$a" 'NR>a && /^Make it executable/ {print NR-3; exit}' "$DOC")
sed -n "${a},${b}p" "$DOC" >"$SB/init.sh"
cd "$SB" && git init -q . && echo "real content" >CLAUDE.md && ln -s CLAUDE.md AGENTS.md
if ! bash init.sh >out 2>&1; then echo "FAIL: script exited nonzero"; cat out; exit 1; fi
[ -f AGENTS.md ] && [ ! -L AGENTS.md ] || { echo "FAIL: AGENTS.md is not a regular file"; exit 1; }
[ "$(readlink CLAUDE.md)" = AGENTS.md ] && [ "$(cat CLAUDE.md)" = "real content" ] || { echo "FAIL: CLAUDE.md not linked to readable AGENTS.md"; exit 1; }
echo "all passed"

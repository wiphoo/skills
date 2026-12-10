#!/usr/bin/env bash
# update-deps.sh must keep going to the fix step when the initial audit exits nonzero (vulnerabilities found).
set -u
HERE=$(cd "$(dirname "$0")/.." && pwd)
SB=$(mktemp -d); mkdir "$SB/bin"
echo '{"name":"x"}' >"$SB/package.json"
# stubs: git reports the sandbox as repo root; npm audit exits 1 like it does when vulnerabilities exist
printf '#!/bin/sh\n[ "$1" = rev-parse ] && echo "%s"; exit 0\n' "$SB" >"$SB/bin/git"
printf '#!/bin/sh\necho "npm $*" >>"%s/calls"\n[ "$1" = audit ] && [ "${2:-}" != fix ] && exit 1\nexit 0\n' "$SB" >"$SB/bin/npm"
printf '#!/bin/sh\necho x\n' >"$SB/bin/node"
chmod +x "$SB/bin/"*
PATH="$SB/bin:$PATH" bash "$HERE/base/update-node-deps/scripts/update-deps.sh" >"$SB/out" 2>&1
if ! grep -q '^npm audit fix' "$SB/calls"; then echo "FAIL: audit findings stopped the script before the fix step"; cat "$SB/out"; exit 1; fi
# pnpm has no `audit fix` subcommand; remediation is `pnpm audit --fix`
: >"$SB/calls"; touch "$SB/pnpm-lock.yaml"
printf '#!/bin/sh\necho "pnpm $*" >>"%s/calls"\nexit 0\n' "$SB" >"$SB/bin/pnpm"; chmod +x "$SB/bin/pnpm"
PATH="$SB/bin:$PATH" bash "$HERE/base/update-node-deps/scripts/update-deps.sh" >"$SB/out" 2>&1
if ! grep -q '^pnpm audit --fix' "$SB/calls"; then echo "FAIL: pnpm remediation did not use 'audit --fix'"; cat "$SB/calls"; exit 1; fi
# repo names with dots must reach the Dependabot call intact
: >"$SB/calls"; rm "$SB/pnpm-lock.yaml"
printf '#!/bin/sh\n[ "$1" = rev-parse ] && echo "%s"\n[ "$1" = remote ] && echo git@github.com:alice/site.dev.git\nexit 0\n' "$SB" >"$SB/bin/git"
printf '#!/bin/sh\necho "gh $*" >>"%s/calls"\necho 0\n' "$SB" >"$SB/bin/gh"; chmod +x "$SB/bin/"*
PATH="$SB/bin:$PATH" bash "$HERE/base/update-node-deps/scripts/update-deps.sh" >"$SB/out" 2>&1
if ! grep -q '^gh api /repos/alice/site.dev/dependabot' "$SB/calls"; then echo "FAIL: dotted repo name mangled"; cat "$SB/calls"; exit 1; fi
echo "all passed"

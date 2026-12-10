#!/usr/bin/env bash
# Tests for install.sh. Each case builds a throwaway repo and targets in a temp dir.
set -u
HERE=$(cd "$(dirname "$0")/.." && pwd)
INSTALL="$HERE/install.sh"
FAILED=0

new_sandbox() {
  SB=$(mktemp -d)
  mkdir -p "$SB/repo" "$SB/t1" "$SB/t2"
  export SKILLS_REPO="$SB/repo" SKILLS_TARGETS="$SB/t1:$SB/t2"
}
mkskill() { mkdir -p "$SB/repo/$1"; printf -- '---\nname: x\n---\n' >"$SB/repo/$1/SKILL.md"; }
run() { OUT=$("$INSTALL" "$@" 2>&1); RC=$?; }
check() { # check <case> <command...>
  local name=$1; shift
  if ! "$@"; then echo "FAIL: $name: $*"; FAILED=1; fi
}
has() { printf '%s\n' "$OUT" | grep -q -E "$1"; }

t_links_new_skill() {
  new_sandbox; mkskill base/foo; run
  check "$FUNCNAME rc" test "$RC" -eq 0
  check "$FUNCNAME link" test "$(readlink "$SB/t1/foo")" = "$SB/repo/base/foo"
  check "$FUNCNAME second target" test "$(readlink "$SB/t2/foo")" = "$SB/repo/base/foo"
  check "$FUNCNAME line" has '^linked foo '
}
t_idempotent_second_run_reports_ok() {
  new_sandbox; mkskill base/foo; run; run
  check "$FUNCNAME ok" has '^ok foo '
  check "$FUNCNAME no relink" bash -c "! printf '%s\n' \"\$1\" | grep -q -E '^(linked|relinked) '" _ "$OUT"
}
t_real_dir_not_overwritten() {
  new_sandbox; mkskill base/foo; mkdir "$SB/t1/foo"; : >"$SB/t1/foo/keep"; run
  check "$FUNCNAME kept" test -f "$SB/t1/foo/keep"
  check "$FUNCNAME not link" test ! -L "$SB/t1/foo"
  check "$FUNCNAME line" has '^skip-real foo '
}
t_stale_symlink_relinked() {
  new_sandbox; mkskill base/foo; ln -s /nonexistent/old "$SB/t1/foo"; run
  check "$FUNCNAME target" test "$(readlink "$SB/t1/foo")" = "$SB/repo/base/foo"
  check "$FUNCNAME line" has '^relinked foo '
}
t_missing_target_skipped() {
  new_sandbox; mkskill base/foo; export SKILLS_TARGETS="$SB/t1:$SB/nope"; run
  check "$FUNCNAME not created" test ! -e "$SB/nope"
  check "$FUNCNAME line" has '^skip-missing '
  check "$FUNCNAME other target" test -L "$SB/t1/foo"
}
t_basename_collision_fails() {
  new_sandbox; mkskill base/foo; mkskill extensions/foo; run
  check "$FUNCNAME rc" test "$RC" -eq 1
  check "$FUNCNAME names both" bash -c "printf '%s\n' \"\$1\" | grep -q base/foo && printf '%s\n' \"\$1\" | grep -q extensions/foo" _ "$OUT"
  check "$FUNCNAME nothing linked" test ! -e "$SB/t1/foo"
}
t_ignore_file_resolves_collision() {
  new_sandbox; mkskill base/foo; mkskill extensions/foo; echo extensions/foo >"$SB/repo/.install-ignore"; run
  check "$FUNCNAME rc" test "$RC" -eq 0
  check "$FUNCNAME winner" test "$(readlink "$SB/t1/foo")" = "$SB/repo/base/foo"
  check "$FUNCNAME line" has '^ignored extensions/foo '
}
t_dry_run_writes_nothing() {
  new_sandbox; mkskill base/foo; run --dry-run
  check "$FUNCNAME no link" test ! -e "$SB/t1/foo"
  check "$FUNCNAME still reports" has '^linked foo '
}
t_dot_dirs_ignored() {
  new_sandbox; mkskill base/foo; mkskill .trash/bar; run
  check "$FUNCNAME no bar" test ! -e "$SB/t1/bar"
  check "$FUNCNAME foo linked" test -L "$SB/t1/foo"
}

t_unknown_argument_rejected() {
  new_sandbox; mkskill base/foo
  for a in --help -n --dryrun; do
    run "$a"
    check "$FUNCNAME $a rc" test "$RC" -eq 2
    check "$FUNCNAME $a wrote nothing" test ! -e "$SB/t1/foo"
  done
  run -v --dry-run
  check "$FUNCNAME extra arg rc" test "$RC" -eq 2
}
t_failed_link_reported() {
  [ "$(id -u)" -eq 0 ] && return 0 # root ignores directory permissions
  new_sandbox; mkskill base/foo; chmod 555 "$SB/t1"; run; chmod 755 "$SB/t1"
  check "$FUNCNAME rc" test "$RC" -ne 0
  check "$FUNCNAME line" has '^failed foo '
  check "$FUNCNAME not reported linked" bash -c "! printf '%s\n' \"\$1\" | grep -q -E '^linked foo .*/t1\$'" _ "$OUT"
  check "$FUNCNAME other target still linked" test -L "$SB/t2/foo"
}

t_relative_repo_gives_absolute_links() {
  new_sandbox; mkskill base/foo
  OUT=$(cd "$SB" && SKILLS_REPO=repo "$INSTALL" 2>&1); RC=$?
  check "$FUNCNAME rc" test "$RC" -eq 0
  check "$FUNCNAME link" test "$(readlink "$SB/t1/foo")" = "$SB/repo/base/foo"
}
t_missing_repo_fails() {
  new_sandbox
  OUT=$(SKILLS_REPO="$SB/nope" "$INSTALL" 2>&1); RC=$?
  check "$FUNCNAME rc" test "$RC" -ne 0
}

for t in t_links_new_skill t_idempotent_second_run_reports_ok t_real_dir_not_overwritten \
  t_stale_symlink_relinked t_missing_target_skipped t_basename_collision_fails \
  t_ignore_file_resolves_collision t_dry_run_writes_nothing t_dot_dirs_ignored \
  t_unknown_argument_rejected t_failed_link_reported \
  t_relative_repo_gives_absolute_links t_missing_repo_fails; do
  "$t"
done
if [ "$FAILED" -eq 0 ]; then echo "all passed"; else echo "FAILED"; exit 1; fi

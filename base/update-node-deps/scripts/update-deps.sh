#!/usr/bin/env bash
set -euo pipefail

# ──────────────────────────────────────────────
# update-deps.sh — audit, fix & recheck Node deps
# ──────────────────────────────────────────────

REPO_ROOT="$(git rev-parse --show-toplevel 2>/dev/null || echo ".")"
cd "$REPO_ROOT"
BRANCH_NAME="fix/deps-$(date +%Y-%m-%d)"

# ---- 1. sync from main ----
echo "=== 1/7: Pulling latest main ==="
git checkout main
git pull

# ---- 2. create fix branch ----
echo ""
echo "=== 2/7: Creating branch $BRANCH_NAME ==="
git checkout -b "$BRANCH_NAME"

# ---- detect package manager ----
if [ -f "pnpm-lock.yaml" ]; then
  PM="pnpm"
elif [ -f "package-lock.json" ]; then
  PM="npm"
else
  PM="npm"
fi
echo "[*] Package manager detected: $PM"

# ---- 3. project info ----
if [ -f "package.json" ]; then
  NAME=$(node -p "try{require('./package.json').name}catch(e){'unknown'}")
  echo "[*] Project: $NAME"
else
  echo "[!] No package.json found"
  exit 1
fi

# ---- 4. Dependabot alerts (via GitHub API) ----
echo ""
echo "=== 3/7: Checking GitHub Dependabot alerts ==="
REMOTE=$(git remote get-url origin 2>/dev/null || true)
if echo "$REMOTE" | grep -qE '(github\.com[:/])'; then
  OWNER_REPO=$(echo "$REMOTE" | sed -E 's|.*github\.com[:/]([^/]+/[^.]+)(\.git)?$|\1|')
  if command -v gh &>/dev/null; then
    ALERTS=$(gh api "/repos/$OWNER_REPO/dependabot/alerts?state=open&per_page=1" --jq 'length' 2>/dev/null || echo "0")
    echo "[*] Open Dependabot alerts: $ALERTS"
    if [ "$ALERTS" -gt 0 ]; then
      echo "[*] Fetching severity breakdown..."
      gh api "/repos/$OWNER_REPO/dependabot/alerts?state=open&per_page=100" \
        --jq 'group_by(.security_advisory.severity) | map({severity: .[0].security_advisory.severity, count: length}) | .[] | "\(.severity): \(.count)"' 2>/dev/null || true
    fi
  else
    echo "[!] gh CLI not installed; skipping Dependabot check"
  fi
else
  echo "[!] No GitHub remote found; skipping Dependabot check"
fi

# ---- 5. outdated check ----
echo ""
echo "=== 4/7: Checking outdated packages ==="
case "$PM" in
  pnpm) pnpm outdated || true ;;  # exits 1 when anything is outdated
  npm)  npm outdated 2>/dev/null || true ;;
esac

# ---- 6. audit & fix ----
echo ""
echo "=== 5/7: Initial vulnerability audit ==="
# audit exits nonzero when it finds vulnerabilities, which is the case we want to fix, so do not abort
rc=0
"$PM" audit || rc=$?
[ "$rc" -eq 0 ] || echo "[!] $PM audit exited $rc (vulnerabilities found, or audit could not run); continuing to fix"

echo ""
echo "=== 6/7: Fixing vulnerabilities ==="
case "$PM" in
  pnpm) pnpm audit --fix || echo "[!] Some issues could not be auto-fixed" ;;
  npm)  npm audit fix || echo "[!] Some issues could not be auto-fixed" ;;
esac

# Update lockfile
case "$PM" in
  pnpm) pnpm install ;;
  npm)  npm install ;;
esac

# ---- 7. Trivy recheck ----
echo ""
echo "=== 7/7: Rechecking with Trivy ==="
if command -v trivy &>/dev/null; then
  trivy fs --scanners vuln --exit-code 0 --no-progress .
else
  echo "[!] Trivy not installed; skipping recheck"
  echo "    Install: https://trivy.dev/latest/docs/installation/"
fi

# ---- summary ----
echo ""
echo "╔══════════════════════════════════════════╗"
echo "║  Fixes applied on: $BRANCH_NAME  ║"
echo "╠══════════════════════════════════════════╣"
echo "║  Next steps:                             ║"
echo "║  1. Review changes: git diff main         ║"
echo "║  2. Run tests                            ║"
echo "║  3. Commit & push:                       ║"
echo "║     git add -A                           ║"
echo "║     git commit -m \"fix(deps): audit fixes\"║"
echo "║     git push -u origin $BRANCH_NAME      ║"
echo "║  4. Create PR: gh pr create --fill       ║"
echo "╚══════════════════════════════════════════╝"

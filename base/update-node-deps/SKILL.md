---
name: update-node-deps
description: Update Node.js library dependencies: detect tech stack from package.json, check outdated packages, audit & fix vulnerabilities, recheck with Trivy, and resolve GitHub Dependabot alerts. Use when working with Node.js projects, updating dependencies, fixing npm/pnpm vulnerabilities, or when user mentions npm audit, Trivy, Dependabot, or dependency updates.
---

# Update Node Dependencies

## Quick start

```
# Run the full git branch → audit → fix → recheck → PR workflow
bash scripts/update-deps.sh
```

## Workflows

### 1. Full dependency update cycle

- [ ] `git checkout main && git pull` — sync with latest
- [ ] `git checkout -b fix/deps-<date>` — create a fix branch (e.g. `fix/deps-2026-06-03`)
- [ ] Read `package.json` — identify project name, main deps, dev deps, scripts
- [ ] Detect package manager (`npm` if `package-lock.json`, `pnpm` if `pnpm-lock.yaml`, default to `npm`)
- [ ] Check **GitHub Dependabot alerts** via `gh api /repos/{owner}/{repo}/dependabot/alerts` — note open alert count & severities
- [ ] Run `$PM outdated` — report which packages are behind
- [ ] Run `$PM audit` — report current vulnerabilities
- [ ] Run `$PM audit fix` (or `$PM audit fix --force` for breaking fixes after review)
- [ ] Run `$PM install` to update lockfile
- [ ] Run tests: `$PM test` or `$PM run test`
- [ ] Run **Trivy filesystem scan** to recheck: `trivy fs --scanners vuln .`
- [ ] Report before/after vulnerability counts (npm audit + Dependabot)
- [ ] `git add -A && git commit -m "fix(deps): ..."`
- [ ] `git push -u origin HEAD`
- [ ] Create PR via `gh pr create --fill` or GitHub MCP

### 2. Manual steps (when script is not enough)

| Situation | Command |
|-----------|---------|
| Update single package | `$PM update <pkg>` |
| Major version bump | `$PM install <pkg>@latest` |
| Dev dependency update | `$PM update -D <pkg>` |
| Interactive audit | `$PM audit` then review each fix |

## Script

See [scripts/update-deps.sh](scripts/update-deps.sh) for the automated workflow.

## Trivy

If Trivy is not installed, install it:

```bash
# Debian/Ubuntu
sudo apt install trivy

# macOS
brew install trivy

# Or use the official script
curl -sfL https://raw.githubusercontent.com/aquasecurity/trivy/main/contrib/install.sh | sh
```

The script uses `trivy fs --scanners vuln .` to scan the project directory for vulnerabilities after fixing.

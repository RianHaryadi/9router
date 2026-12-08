# T10 — Auto-update fix + upstream v0.5.128 sync + deploy fork.22

Tanggal: 2026-12-08
Goal: repair the fork's broken auto-update, sync upstream v0.5.128, deploy to vps-kantor without losing data.

## Root cause of the dead auto-update

`sync-upstream.yml` failed 23 Nov, 30 Nov, 7 Dec 2026 — 3 weeks running:

```
! [remote rejected] HEAD -> sync/upstream-YYYYMMDD (refusing to allow a
  GitHub App to create or update workflow `.github/workflows/docker-publish.yml`
  without `workflows` permission)
```

`GITHUB_TOKEN` is a GitHub App installation token and can NEVER write
`.github/workflows/`. Not a permissions setting — a hard restriction.

## T10-a — Auto-update fix | DONE 994f071f

- `.github/workflows/sync-upstream.yml`: added `git checkout master -- .github/workflows/`
  before the sync commit, so the pushed branch carries byte-identical workflow
  files to master. GitHub allows modifying a workflow that exists unchanged
  elsewhere; it rejects creating/altering one.
- Trade-off (accepted, same as ROADMAP §3): upstream workflow changes are NOT synced.
- Repo setting: `can_approve_pull_request_reviews: true` via
  `gh api -X PUT repos/OWNER/REPO/actions/permissions/workflow`
  (the flag must be a JSON boolean; a quoted string returns HTTP 422).
- **Verified end-to-end**: run `48069758469` = success, pushed the branch and
  auto-opened PR #7. First green sync run after 3 weeks of failures.
  PR #7 closed (duplicate of the manual sync below).

## T10-b — Version mismatch | DONE de646791

`cli/package.json` was `fork.20` while root was `fork.21` — the release
workflow's version gate would reject any new tag. Aligned.

## T10-c — Push 3 unpushed commits | DONE

`ecfd1e7f`, `83190d9d`, `fcb71a2f` were local-only. Pushed to
`origin/release/fork.19` + tag `v0.5.119-fork.21`. Release workflow
`48062267105` succeeded (all 4 jobs green) — proof the version gate works.

## T10-d — Sync upstream v0.5.128 | DONE ce9579cc (PR #6, merged as b38480dd)

12 conflicts, all resolved manually (kept fork features + upstream changes):
- `chatCore.js` — guarded Caveman/Ponytail + PII redaction + `applyReaAllow`
- `auth.js` — health taxonomy `filterByHealth`/`classifyError` + upstream
  `recoverCodexRateLimitLocks`
- `providerConnectionResponse.js` — fork secret list **+ `opendesignControlKey`**
  (upstream's new OpenDesign secret; the one place the merge is stricter than upstream)
- `models/route.js` — fork restricted-key allow-list + upstream `getThinkingLevels`
- `ProviderLimits/index.js` — fork theme tokens + upstream bulk handler
- `UsageChart.js` — fork CSS chart vars + upstream `fmtCompactTokens`
- `HeaderLanguage.js` — upstream `getPreferredLocale`
- `package.json` + `cli/package.json` — `0.5.128-fork.22` (scheme `<upstream>-fork.<n>`, counter monotonic)
- 2 test files — merged unions

No upstream workflow file was imported: all of `.github/workflows/` stayed
fork-specific (verified per-file against `upstream/master`).

**Verification**: eslint identical before/after (3 pre-existing problems, 0 new);
full suite **5737 passed / 0 failed** (baseline was 5295 / 0 — 442 new upstream
tests, 0 regressions).

## T10-e — Release v0.5.128-fork.22 | DONE

- Tag `v0.5.128-fork.22` pushed -> GHCR workflow `48069989900` all green.
- Fork publishes to **GHCR only** (`publish_dockerhub` is true only when
  `REPOSITORY === "decolua/9router"`), but production pulls Docker Hub
  `teamdevfotre/9router`. So the shipped image is built locally:
  `docker buildx build --platform linux/amd64 --build-arg APP_VERSION=0.5.128-fork.22 -t teamdevfotre/9router:0.5.128-fork.22 --load .` -> exit 0
- Pushed: digest `sha256:9927f132c674fb281719bcda0e21bc570faafc204f4cbeef9e949333c5e6b6c8`
  (amd64 manifest `sha256:0c5b4b2c…`), verified via `imagetools inspect` + Docker Hub API.
- Image label + `/app/package.json` version both = `0.5.128-fork.22`.

## T10-f — Deploy vps-kantor | DONE

Order: VACUUM INTO backup -> compose `image:` bump -> `pull` -> `up -d`.
DB is a host bind mount, so the recreate does not touch it; the backup is
still the safety net.

Production before: image `teamdevfotre/9router:0.5.119-fork.21`, container Up
12 days, `GET /api/health` 200, 85509 usageHistory rows, 26 providerConnections,
5 apiKeys.

## T10-g — Disk | DONE

Root fs was 86% full (15 G free); `data/db/backups` held 12 G. The 8 daily
`auto-*.sqlite` files are raw copies of a 1.45 GB live DB, so they carry its
free pages: `VACUUM INTO` of the same DB is only 0.59 GB (0.76 G reclaimable).
Pruned old daily backups (retention now age AND total size), compacted the
keepers, and fixed the cron to back up with `VACUUM INTO` so each file is
compacted. `data.sqlite` was never touched.

## Disk finding worth remembering

`VACUUM INTO` of the live 1.35 GB DB -> 0.59 GB. Eight daily backups at the
live size byte-for-byte = mostly bloat, not eight distinct datasets. A cron
that prunes only by `-mtime` keeps a window whose SIZE is set by the DB, not by
the count.

## Deploy path note

`ssh vps-kantor` times out from the workstation LAN; `-J instabox` works
(ProxyJump — the local key still authenticates end-to-end through the tunnel).

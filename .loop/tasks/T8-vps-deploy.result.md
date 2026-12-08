SKILLS LOADED: `remote-host-access-management` (Hermes Brain, v1.0.0) — Rules 0/1/2/3/6 (host classification, `IdentitiesOnly`, alias verify, capacity) + Production container deployment section (build/push/pull/recreate as separate gates; Coolify stored-compose source of truth via Eloquent + `instant_remote_write_file`; `--no-deps --pull never` recreate; sibling ID comparison; mandatory post-recreate patch; rollback discipline). Host registry: `vps-kantor` = 72.61.141.230 / `srv1648533` / root / **production**.

STATUS: **done** — fork.16 deployed live on vps-kantor, all gates passed, no rollback.

---

TARGET

| Item | Value |
|---|---|
| SSH alias | `vps-kantor` → `72.61.141.230:22`, user `root`, key `~/.ssh/id_ed25519_growvia` |
| Identity (real connect) | `hostname=srv1648533`, `whoami=root` ✓ |
| Service UUID | `dwdbsvhv321uo2u42bzbnpsn` (Coolify `services.id=27`, name `service-fm9gp08isse5awjiocb4zt9y`) |
| Container | `9router-dwdbsvhv321uo2u42bzbnpsn` (only) |
| Workdir | `/data/coolify/services/dwdbsvhv321uo2u42bzbnpsn/` |

BEFORE

- Container `74f49a8da98a` — image `teamdevfotre/9router:0.5.119-fork.15`, ImageID `sha256:9e704d457be0…`, Up 3 days.
- Mounts: `…/data → /app/data` (rw) ✓ + `…/config.yaml → /app/config.yaml` (ro). Ports `20128/tcp → 0.0.0.0:20128` + `[::]:20128` ✓.
- Sibling `headroom-dwdbsvhv321uo2u42bzbnpsn` = ID `9bf20abd3bdc`, image `ghcr.io/headroomlabs-ai/headroom:code`, Up 8 days (healthy).
- Running container count: **46** (before and after — no collateral).
- Capacity: disk `/` 96G, 35G avail (>10GB ✓); mem 7.8Gi total / 3.0Gi available; swap 6.0Gi; 2 vCPU. 46 containers — shared production box, not touched beyond scope.
- Backup re-verified: `…/db/backups/predeploy-v0.5.119-fork.16-20261122-073020/data.sqlite` sha256 `cc50fa48a0d41cc7410881ea1cd6b91e7c3bb53ab3d168a45a55c01ab45e4d22` ✓ (matches brief), `PRAGMA quick_check` → **ok**.
- DB live baseline: `schemaVersion=12`, `backupSchemaVersion=12`, `appVersion=0.5.119-fork.15`, `quick_check=ok`.
- Counts BEFORE: apiKeys 8, providerConnections 33, combos 7, teamMembers 2, usageHistory 44981, fallbackEvents 3032, promptTemplates 0, usageDaily 26, proxyPools 0.
- Live DB sha256 BEFORE: `a956a542240b40d3d9106fe0539b8c14bb008ffa3589da1d85a71e30368eb85b`.

IMAGE DIGEST

- `docker pull teamdevfotre/9router:0.5.119-fork.16` on VPS → `Digest: sha256:f50d38ecae003829d55b0ffb4c22ef211b74faa2849a88ebd70aeb1f938955b4` — **matches brief exactly**.
- Local `RepoDigests` = `teamdevfotre/9router@sha256:f50d38ec…`; ImageID == index digest; `Arch=amd64`, `Os=linux`; label `org.opencontainers.image.version=0.5.119-fork.16`.
- `docker buildx imagetools inspect` → platform manifest `sha256:2c29135c16100b9e83654996836eb63f7bf5f16864e1c5e4fb0b55711ed9cad6` (linux/amd64) ✓ matches brief; attestation manifest `sha256:2834a52e…` present.

SOURCE-OF-TRUTH UPDATE

- Coolify record located in Postgres `coolify` DB, table `services`, `id=27` — fields `docker_compose_raw` (828 B) and `docker_compose` (6874 B), `compose_parsing_version=5`.
- Discovered drift: `docker_compose_raw` pinned `fork.15`; `docker_compose` (parsed) still pinned **`fork.4`**; the generated workdir compose pinned `fork.15` (identical to DB parsed except the image line). Both stored fields were updated — raw `fork.15` → `fork.16`, parsed `fork.4` → `fork.16` — each with **exactly one** replacement, headroom pin and every other byte preserved (length deltas 0 and 1 = the tag-length change only).
- Update executed through Coolify's own **Eloquent model** (`App\Models\Service::find(27)`, `->save()`), then Coolify's own writer `instant_remote_write_file($service->server, $service->workdir().'/docker-compose.yml', $service->docker_compose)` synced the workdir compose **without** regenerating `.env` (`.env` mtime and 7 lines unchanged).
- Readback from DB after save: `raw_16=1 parsed_16=1 raw_15=0 parsed_15=0 parsed_4=0`; RAWLEN 828 / PARSEDLEN 6875 preserved.
- Workdir compose readback: line 3 `image: 'teamdevfotre/9router:0.5.119-fork.16'`, line 90 `image: 'ghcr.io/headroomlabs-ai/headroom:code'` (unchanged).
- `docker compose config --images` → `teamdevfotre/9router:0.5.119-fork.16` + `ghcr.io/headroomlabs-ai/headroom:code` ✓.
- Timestamped copy of previous workdir compose saved: `docker-compose.yml.bak-before-fork16-20261122T115736Z` (6875 B).

DEPLOY

- `docker compose up -d --no-deps --pull never 9router` (no `down`, no `--pull`, no other service) → `Recreated` / `Started`.
- New container ID `7f8416bf539f760805cfb41ae91c6c1ee38baa5e102457ac890d9b4a8489db88`, `Config.Image=teamdevfotre/9router:0.5.119-fork.16`, `Image=sha256:f50d38ec…` ✓, status Up.
- Mounts and ports preserved exactly (`…/data → /app/data` rw, `…/config.yaml` ro, `20128 → 20128`).
- Boot log clean: `▲ Next.js 16.4.6 ✓ Ready`, `[DB] Driver: better-sqlite3 | file: /app/data/db/data.sqlite`. **No migration lines, no error loop, no fatal/unhandled** (`grep -icE 'error|migration|fatal|unhandled'` over logs since deploy → **0**). Only benign warnings: MODULE_TYPELESS_PACKAGE_JSON notice (pre-existing) and `[HEADROOM] reported token delta, but messages and outbound JSON shrank <5%` (headroom proxy telemetry, pre-existing behaviour, non-fatal).
- Runtime version inside container: `require('/app/package.json').version` → **0.5.119-fork.16** ✓.

PATCH

- Mandatory idempotent patch executed: `sh /data/coolify/services/dwdbsvhv321uo2u42bzbnpsn/patch-9router-thinking.sh` → **exit 0**.
- 10 files patched, MODE=apply, "patch + restart done":
  - A:model-entry,B:pattern → `chunks/24.js` (+2), `chunks/412.js` (+2), `chunks/8402.js` (+2)
  - C:retry-502 → `chunks/2840.js`, `chunks/3982.js`, `chunks/4933.js`, `chunks/6297.js`, `chunks/9764.js` (+1 each), `app/api/oauth/xiaomi-mimo/auto-import/route.js` (+1), `app/api/oauth/zed/import/route.js` (+1)
- Patch ran after the recreate (patch survives because it is applied in-container), then the container was restarted by the script — final container ID unchanged (`7f8416bf539f`), confirming the restart did not recreate the container.

DB BEFORE-AFTER

| Table | BEFORE | AFTER | Δ |
|---|---|---|---|
| apiKeys | 8 | 8 | 0 |
| providerConnections | 33 | 33 | 0 |
| combos | 7 | 7 | 0 |
| teamMembers | 2 | 2 | 0 |
| promptTemplates | 0 | 0 | 0 |
| usageDaily | 26 | 26 | 0 |
| proxyPools | 0 | 0 | 0 |
| usageHistory | 44981 | 45019 | **+38** |
| fallbackEvents | 3032 | 3043 | **+11** |

- `_meta`: `schemaVersion=12` (unchanged ✓ — no migration), `backupSchemaVersion=12`, `appVersion=0.5.119-fork.15 → 0.5.119-fork.16` ✓.
- `totalRequestsLifetime` 44981 → 45019 (+38).
- `PRAGMA quick_check` → **ok** after deploy.
- **Delta explanation (not hidden):** usageHistory +38 and fallbackEvents +11 are live production traffic counters, not migration or schema artifacts — the running service was actively serving real requests during the deploy window (the boot log itself shows headroom token-delta warnings for 207KB–211KB request bodies within the first 30s, i.e. real user chat traffic). No rows were rewritten; all configuration/count tables are bit-identical, and `schemaVersion` did not move. This is expected telemetry drift, not corruption. No DB restore was performed (correct — app did not fail).

SMOKE

- Public, no auth: `GET http://9router.aidonext.com:20128/login` → **200**; `GET http://9router.aidonext.com:20128/api/health` → **200** `{"ok":true}` (both at T0 and T+30s and T+65s).
- Loopback equivalent: `/login` 200, `/api/health` 200 `{"ok":true}`.
- Authenticated smoke (password obtained transiently **inside** the remote container env via `docker exec … node -e`, JSON body built with `JSON.stringify`, written to a temp file inside the container, `docker cp`d out, `curl --data-binary @file`; cookie jar via `mktemp` with `trap` cleanup; password/cookie never printed):
  - `POST /api/auth/login` → **200** `{"success":true,"mustChangePassword":false,"role":"owner","username":null}`
  - cookie jar populated (4 lines), `GET /dashboard/endpoint` with cookie → **200** ✓
- Wave 9 marker check on the deployed bundle (counts / file names only, no secrets):
  - `Workspace` = 45 hits, `Monitor` = 60, `Tools` = 219 across `/app/.next/static` + `/app/.next/server`
  - fixed mask bullet present: `"•".repeat(8)` found in `1884-fcf2e107b915e374.js` and `556.js`; mask logic confirmed in deployed minified code: `t.length<=10?t.slice(0,2)+y:t.slice(0,6)+y+t.slice(-4)` where `y="•".repeat(8)` — i.e. the fixed `MASK_BULLETS` + `keyMaskView` behaviour is present in the running bundle (identifiers are minified away in the production build, hence 0 hits on the literal strings `MASK_BULLETS`/`keyMaskView`; the semantic markers are confirmed by their compiled form).
  - No headless browser was used; per the dispatch, source markers + HTTP/auth smoke are accepted.

SIBLING INVARIANTS

| Container | ID BEFORE | ID AFTER | Status |
|---|---|---|---|
| `headroom-dwdbsvhv321uo2u42bzbnpsn` | `9bf20abd3bdc` | `9bf20abd3bdc` | Up 8 days (healthy) — **unchanged** |
| `9router-dwdbsvhv321uo2u42bzbnpsn` | `74f49a8da98a` | `7f8416bf539f` | Up, fork.16 (intended change) |

- Total running containers 46 → 46. No sibling container was recreated, restarted, or removed. No compose `down`. No prune, no package install, no firewall change, no secret read/print, no data content edited.

BACKUP

- Pre-deploy backup: `/data/coolify/services/dwdbsvhv321uo2u42bzbnpsn/data/db/backups/predeploy-v0.5.119-fork.16-20261122-073020/data.sqlite` — sha256 `cc50fa48a0d41cc7410881ea1cd6b91e7c3bb53ab3d168a45a55c01ab45e4d22`, 37,879,808 B, `quick_check=ok`. **Not modified, not restored.**
- Rollback image (fork.15) still present locally on the VPS (`sha256:9e704d45…`) for a pin revert if ever needed.
- New compose backup: `…/docker-compose.yml.bak-before-fork16-20261122T115736Z`.

ROLLBACK STATUS

- **Not needed and not triggered.** No mismatch, no unhealthy service, no auth-smoke failure, no DB quick_check failure, no missing mount, no sibling restart, no patch failure.

EVIDENCE (external read-back, all from `vps-kantor`)

1. `ssh -o BatchMode=yes vps-kantor 'hostname; whoami; df -h /; free -h'` → `srv1648533 / root`, 35G avail, 3.0Gi mem avail.
2. `docker ps … | grep dwdbsvhv321uo2u42bzbnpsn` → before `74f49a8da98a … fork.15`, after `7f8416bf539f … fork.16`; headroom `9bf20abd3bdc` both times; total running 46 both times.
3. `docker inspect 9router-…` → `Config.Image=teamdevfotre/9router:0.5.119-fork.16`, `Image=sha256:f50d38ec…`; mounts `/app/data` rw + `/app/config.yaml` ro; port `20128→20128`.
4. `docker image inspect …:fork.16` → `RepoDigests=[teamdevfotre/9router@sha256:f50d38ec…]`, `Arch=amd64`, version label `0.5.119-fork.16`.
5. `docker pull` → registry digest `sha256:f50d38ec…`; `docker buildx imagetools inspect` → amd64 manifest `sha256:2c29135c…`.
6. Coolify DB readback (`psql` inside `coolify-db`): `services.id=27`, `docker_compose_raw` and `docker_compose` each contain exactly one `0.5.119-fork.16` and zero `fork.15`/`fork.4`; headroom pin intact in both.
7. Workdir `docker-compose.yml` readback → fork.16 at line 3; `docker compose config --images` → fork.16 + headroom unchanged.
8. `docker logs --since 10m` → Next.js ready, `[DB] Driver: better-sqlite3`, no migration/error lines (error-pattern count 0).
9. DB readback via `sqlite3 file:…?mode=ro` → `quick_check=ok`, `schemaVersion=12`, `appVersion=0.5.119-fork.16`, counts as tabled above.
10. `curl http://9router.aidonext.com:20128/api/health` → `{"ok":true}` code 200 at T0/T+30s/T+65s; `/login` → 200.
11. Auth smoke → login 200 `{"success":true,…,"role":"owner"}`, `/dashboard/endpoint` 200 with session cookie.
12. Bundle markers → `Workspace`/`Monitor`/`Tools` present (45/60/219); `"•".repeat(8)` + `slice(0,6)+y+t.slice(-4)` mask logic present in `1884-fcf2e107b915e374.js`, `556.js`.
13. Patch script → exit 0, 10 files patched, MODE=apply, "patch + restart done".
14. Cleanup → temporary PHP updater removed from host `/tmp` and from inside the `coolify` container (verified gone).

NOTES

- Only the 9router service was touched. `headroom` sibling, the other 44 containers, Coolify itself, postgres/redis, and the host OS were not modified.
- The stored parsed compose had drifted to `fork.4` while raw/workdir were at `fork.15`; both stored fields were normalised to `fork.16` in this single update so a future Coolify redeploy cannot resurrect an old pin.
- Port 20128 serves plain HTTP by design of the current deployment (pre-existing; unchanged).
- Temporary deployment scripts were removed from both the host and the Coolify container after use; no orchestration or secret material was left behind.

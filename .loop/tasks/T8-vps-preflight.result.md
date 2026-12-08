SKILLS LOADED: remote-host-access-management (Hermes Brain; Rules 0/1/2/3/6 + Production-container-deployment section applied; host-registry confirms `vps-kantor` = 72.61.141.230 / srv1648533 / root / production)

STATUS: done

TARGET:
- `ssh -G vps-kantor` → `72.61.141.230:22 as root, key ~/.ssh/id_ed25519_growvia`. Real connect: `hostname=srv1648533`, `whoami=root`. Identity matches brief. ✓
- 9router container uniquely matched by suffix: `9router-dwdbsvhv321uo2u42bzbnpsn` (1 exact hit; headroom sibling `headroom-dwdbsvhv321uo2u42bzbnpsn` also carries the suffix but is a different service). No other container matched. OmniRoute not touched.

CAPACITY:
- Mem: 7.8Gi total, 4.9Gi used, 2.8Gi available. Swap 6.0Gi, 3.1Gi used. ⚠️ Moderate pressure but not critical (available 2.8Gi > image-pull headroom).
- Disk `/`: 96G, 61G used, **36G avail (64%)** → >10GB, not blocked.
- 2 vCPU, 46 docker containers. Shared production box (contentflow, CRM, kicauai, whatsapp-gateway, supabase ×4, Coolify) per host registry.
- ⚠️ containerd image store (per registry): image updates cost ~3× compressed bytes on disk; one more 9router image layer ≈ manageable within 36G but do not stack retries.

CURRENT DEPLOYMENT:
- Container `74f49a8da98a` = `/9router-dwdbsvhv321uo2u42bzbnpsn`, image **`teamdevfotre/9router:0.5.119-fork.15`**, image ID `sha256:9e704d457be0…`, RepoDigest `teamdevfotre/9router@sha256:9e70…`, status Up 3 days, no healthcheck defined.
- Port: host 20128 → container 20128/tcp.
- Mount: bind `/data/coolify/services/dwdbsvhv321uo2u42bzbnpsn/data` → `/app/data` (rw). ✓ matches brief.
- Env names only (values redacted): INITIAL_PASSWORD, DATA_DIR, PORT, HOSTNAME, NODE_ENV, LOG_LEVEL, STREAM_*_TIMEOUT_MS, FETCH_CONNECT_TIMEOUT_MS, COOLIFY_* metadata.
- Coolify workdir = `/data/coolify/services/dwdbsvhv321uo2u42bzbnpsn/`; source of truth for image pin = its `docker-compose.yml` (current pin `teamdevfotre/9router:0.5.119-fork.15`; headroom = `ghcr.io/headroomlabs-ai/headroom:code`). Historical: 5 compose backups + deploy-compose for fork.2 already in workdir; runbook `RUNBOOK-20261112.md` documents the mandatory post-recreate patch step (below).
- ⚠️ IMAGE SOURCE: production pulls from **`teamdevfotre/9router` (Docker Hub), not GHCR.** Local repo's docker-publish.yml publishes GHCR only for the fork. The fork.16 image must exist on Docker Hub `teamdevfotre/9router` (or the pin/compose flow must change) BEFORE deploy. **No fork.16 image was verified anywhere** — local GHCR check (T8 repo audit) found only `0.5.119-fork.1`.

DB SNAPSHOT (all queries `?mode=ro`):
- DB: `/data/coolify/services/dwdbsvhv321uo2u42bzbnpsn/data/db/data.sqlite`, 36.1M (+wal 52.3K, shm 32K). Note: a stale `backup-pre-fix.sqlite` (26.2M) sits in the same db/ dir.
- `PRAGMA quick_check` → **ok**.
- `_meta`: schemaVersion=**12**, backupSchemaVersion=12, appVersion=0.5.119-fork.15. **Target schema is also 12 — the fork.16 deploy performs NO schema migration** (state.md's "schema v3→v4" is stale; both code versions are at v12).
- Counts: apiKeys 8, providerConnections 33, combos 7, teamMembers 2, promptTemplates 0, usageHistory 43508, usageDaily 26, proxyPools 0, fallbackEvents 2679.
- Current data.sqlite sha256: `74bc79160a627ce4d985449d8586e0079e1903261f95e8830f5896a029dc86bc`.
- Secrets never printed (jwt-secret, auth/, .env content untouched).

BACKUP (authorized, created):
- Path: `/data/coolify/services/dwdbsvhv321uo2u42bzbnpsn/data/db/backups/predeploy-v0.5.119-fork.16-20261122-073020/`
- Contents: `data.sqlite` (37,879,808 B, via sqlite3 `.backup` from read-only source) + `docker-compose.yml.meta` (config metadata, 6875 B; non-secret, no env values).
- Integrity: `PRAGMA quick_check` on backup → **ok**; counts match live (apiKeys 8, providerConnections 33).
- sha256: `cc50fa48a0d41cc7410881ea1cd6b91e7c3bb53ab3d168a45a55c01ab45e4d22`.
- Owner/mode: root:root, 644 (matches sibling files in db/). Parent `backups/` pre-existed.

BASELINE SMOKE (public, no auth):
- `http://9router.aidonext.com:20128/login` → **HTTP 200**. `/api/health` → **200 `{"ok":true}`**.
- ⚠️ Port 20128 serves **plain HTTP**, not TLS (`curl https://…:20128` → `wrong version number`). HTTPS baseline impossible on this port; smoke checks are HTTP-only by design of the current deployment. DNS resolves to 72.61.141.230 as expected.

DEPLOY PLAN (NOT executed — for lead approval):
1. Preconditions: verify image `teamdevfotre/9router:0.5.119-fork.16` exists on Docker Hub (`docker buildx imagetools inspect teamdevfotre/9router:0.5.119-fork.16`) and matches arch linux/amd64. If the release pipeline only publishes GHCR, push/pull-through to Docker Hub first — do not change the compose flow silently.
2. Coolify source-of-truth update (per skill's Production-container-deployment section): update the image pin in Coolify's stored compose for the service (docker_compose_raw + parsed), replacing exactly `0.5.119-fork.15` → `0.5.119-fork.16`; then Coolify's own writer flushes the workdir `docker-compose.yml`. Do NOT hand-edit the generated compose only (it gets overwritten).
3. Recreate ONLY the target service: `docker compose -f /data/coolify/services/dwdbsvhv321uo2u42bzbnpsn/docker-compose.yml up -d --no-deps --pull always 9router` (Coolify's redeploy button does the same). Headroom and all sibling containers untouched — verify by comparing their container IDs before/after.
4. **MANDATORY (runbook)**: re-apply the thinking patch after recreate — `sh /data/coolify/services/dwdbsvhv321uo2u42bzbnpsn/patch-9router-thinking.sh` (idempotent; /app comes from the image).
5. Post-verify: container image tag + RepoDigest = fork.16; `docker logs --since 5m 9router-dwdbsvhv321uo2u42bzbnpsn` clean boot, `[DB] schemaVersion` unchanged at 12, no migration lines; `http://9router.aidonext.com:20128/login` 200; `/api/health` `{"ok":true}`; sidebar shows WORKSPACE/MONITOR/TOOLS groups; masked-key behaviour on remote session.
6. Schema safety: no migration expected (12→12), so the auto pre-schema backup in-container will not trigger; the manual backup above is the recovery artifact.
- ROLLBACK: `docker compose up -d --no-deps` with pin reverted to `0.5.119-fork.15` (image already on host, image ID sha256:9e704d45…), re-run patch script; DB restore only if corrupted: stop container, copy `backups/predeploy-v0.5.119-fork.16-20261122-073020/data.sqlite` over `db/data.sqlite` (manual, per backup.js: no automated restore), start.

BLOCKERS: none hard. Two watch items: (1) fork.16 image not yet proven present on Docker Hub `teamdevfotre/9router` — deploy precondition; (2) RAM/swap moderate pressure on shared box — schedule recreate off-peak.

EVIDENCE:
- `ssh -G vps-kantor` → `72.61.141.230:22 as root key=~/.ssh/id_ed25519_growvia`; connect test → `srv1648533 / root`.
- `free -h`: 7.8Gi/4.9Gi used, avail 2.8Gi; swap 6.0Gi/3.1Gi used. `df -h /`: 96G/61G/36G avail. `nproc` → 2. `docker ps -q | wc -l` → 46.
- `docker ps` grep suffix → exactly `9router-dwdbsvhv321uo2u42bzbnpsn` + `headroom-dwdbsvhv321uo2u42bzbnpsn`.
- Inspect: ID 74f49a8da98a…, IMAGE=teamdevfotre/9router:0.5.119-fork.15, Up 3 days, port 20128→20128, bind `/data/coolify/services/dwdbsvhv321uo2u42bzbnpsn/data`→`/app/data` rw.
- Workdir listing: RUNBOOK-20261112.md, docker-compose.yml (+5 .bak/.deploy variants), patch-9router-thinking.{js,sh}, data/, headroom-data/. `config --images` → fork.15 pin confirmed.
- DB: quick_check ok; _meta schemaVersion=12, appVersion=0.5.119-fork.15; counts above; live sha256 74bc7916….
- Backup: quick_check ok on backup; sha256 cc50fa48…; ls shows data.sqlite 37,879,808 B + docker-compose.yml.meta 6875 B.
- Smoke: /login 200, /api/health 200 {"ok":true} over http; https on 20128 → SSL wrong-version-number (plain-HTTP port).
- No state changed: no container restart/recreate, no compose up/down, no prune, no Coolify write, no env values printed.

NOTES:
- Assumptions: "9router.aidonext.com:20128" is the intended public origin (matches container port bind). The service is Coolify-managed (env metadata + workdir layout), so the deploy must go through Coolify's stored compose, per skill guidance — editing the generated file alone risks a silent rollback to fork.15 on next redeploy.
- Containerd store note from host registry: disk cost per image update ~3×; current 36G free is adequate for one more 9router image.
- The stale `backup-pre-fix.sqlite` in db/ predates this task and was left untouched.

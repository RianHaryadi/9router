# T8 PRODUCTION DEPLOY — vps-kantor exact 9router service

ROLE: Production deploy operator. User explicitly authorized deploy to vps-kantor. Authorized changes are LIMITED to the exact 9router service/image pin and recreation below. Do not touch any sibling container, data content, secrets, firewall, packages, disk cleanup, or other Coolify app.

Load Hermes skill `remote-host-access-management` first; follow its Production container deployment section.

TARGET
- SSH alias `vps-kantor` = hostname `srv1648533`, root, production.
- Service UUID/suffix: `dwdbsvhv321uo2u42bzbnpsn`.
- Container: `9router-dwdbsvhv321uo2u42bzbnpsn` ONLY.
- Workdir: `/data/coolify/services/dwdbsvhv321uo2u42bzbnpsn/`.
- Bind: `/data/coolify/services/dwdbsvhv321uo2u42bzbnpsn/data` → `/app/data` rw.
- Current expected image: `teamdevfotre/9router:0.5.119-fork.15`.
- Target image: `teamdevfotre/9router:0.5.119-fork.16`.
- Expected Docker Hub index digest: `sha256:f50d38ecae003829d55b0ffb4c22ef211b74faa2849a88ebd70aeb1f938955b4` (linux/amd64 manifest `sha256:2c29135c16100b9e83654996836eb63f7bf5f16864e1c5e4fb0b55711ed9cad6`).
- Verified backup: `/data/coolify/services/dwdbsvhv321uo2u42bzbnpsn/data/db/backups/predeploy-v0.5.119-fork.16-20261122-073020/data.sqlite`, sha256 `cc50fa48a0d41cc7410881ea1cd6b91e7c3bb53ab3d168a45a55c01ab45e4d22`, quick_check ok.

PRECHECK — ABORT ON MISMATCH
1. Verify SSH identity hostname/user, disk >10GB, current exact container unique, image fork.15, mount exact, current `/api/health` 200.
2. Re-verify backup file hash + SQLite `PRAGMA quick_check=ok`.
3. Record BEFORE IDs/status for target AND every sibling container carrying suffix (especially headroom). Record DB schemaVersion, appVersion, quick_check, counts: apiKeys/providerConnections/combos/teamMembers/usageHistory/fallbackEvents. Never print secrets/rows.
4. Verify remote registry digest/tag and pull exact target image. After pull, verify local RepoDigest/arch/release label; abort if tag/digest mismatch.

SOURCE-OF-TRUTH UPDATE
5. Determine Coolify service record for UUID `dwdbsvhv321uo2u42bzbnpsn`. Read stored raw/parsed Compose and generated workdir compose. Replace EXACTLY ONE image pin `teamdevfotre/9router:0.5.119-fork.15` → `teamdevfotre/9router:0.5.119-fork.16` in BOTH Coolify stored raw/parsed Compose fields through Coolify's application model/Eloquent, preserving complete values. Use Coolify's own writer to sync workdir compose. Do not hand-edit only generated compose. If no matching model/source fields can be proven, STOP BLOCKED before recreate.
6. Read back DB model + workdir compose; `docker compose config --images` must show target fork.16 for 9router and unchanged headroom image. Save a timestamped copy of previous compose in workdir.

RECREATE EXACT SERVICE
7. Recreate ONLY service `9router` with `docker compose ... up -d --no-deps --pull never 9router`. Never compose down. Verify sibling container IDs unchanged.
8. Run mandatory idempotent patch exactly: `sh /data/coolify/services/dwdbsvhv321uo2u42bzbnpsn/patch-9router-thinking.sh`. Capture exit/status without printing secrets.

POST-VERIFY
9. Target container new ID, image tag fork.16, expected RepoDigest/layer identity, bind/port preserved, status Up. Logs since deployment: clean boot, schema stays 12, no migration/error loop.
10. DB live `quick_check=ok`; schemaVersion 12; appVersion should update to fork.16; all BEFORE counts exactly unchanged unless unavoidable health telemetry—if usage/fallback counts change, explain delta, never hide it.
11. Public HTTP smoke: `/login` 200; `/api/health` 200 `{ok:true}`. Authenticated smoke WITHOUT printing credential: obtain existing INITIAL_PASSWORD only inside remote shell/container env, use it transiently to POST `/api/auth/login`, cookie jar in remote `mktemp` with trap cleanup; verify login 200/success and `/dashboard/endpoint` 200. Never echo password/cookie.
12. Verify deployed static/source bundle contains Wave 9 markers (`Workspace`, `Monitor`, `Tools`, fixed `MASK_BULLETS`, `keyMaskView`) using counts/file names only, no secrets. If feasible use headless browser already present; do not install packages. Do not fail solely if browser absent—source markers + HTTP/auth smoke accepted.
13. Verify all sibling suffix container IDs/status unchanged and public service stable for at least two health checks 30s apart.

ROLLBACK TRIGGERS
Any mismatch, unhealthy service after 90s, auth smoke failure, DB quick_check failure, missing mount, sibling restart, or patch failure → rollback image pin in Coolify stored raw+parsed Compose to fork.15, sync writer, recreate ONLY 9router with `--no-deps --pull never`, rerun patch, verify health/DB. Restore DB backup ONLY if DB integrity/counts prove corruption; never restore merely for app failure.

ARTIFACT `.loop/tasks/T8-vps-deploy.result.md`:
SKILLS LOADED / STATUS done|rolled-back|blocked / BEFORE / SOURCE-OF-TRUTH UPDATE / DEPLOY / IMAGE DIGEST / PATCH / DB BEFORE-AFTER / SMOKE / SIBLING INVARIANTS / BACKUP / ROLLBACK STATUS / EVIDENCE / NOTES.
Artifact mandatory. End turn.
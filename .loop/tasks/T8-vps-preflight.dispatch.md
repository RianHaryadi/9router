# T8 VPS PREFLIGHT + BACKUP — vps-kantor production

ROLE: Production release engineer. Authorized remote read-only audit + backup creation only. Do NOT change image pin, recreate/restart/stop/remove container, deploy, migrate, or modify Coolify state.

Load Hermes skill `remote-host-access-management` first; state exact skill.

TARGET RESOLUTION
- Alias `vps-kantor` = `72.61.141.230`, root, production, hostname expected `srv1648533`.
- 9router target known from operator memory: suffix `dwdbsvhv321uo2u42bzbnpsn`, domain `9router.aidonext.com:20128`, bind `/data/coolify/services/dwdbsvhv321uo2u42bzbnpsn/data` → `/app/data`.
- Never touch OmniRoute or any other shared container.

PROCEDURE
1. Verify `ssh -G vps-kantor` target and real connect: hostname/user. Abort if identity differs.
2. Read-only capacity: free/df/nproc/docker container count. Report risk; do not prune.
3. Find exact 9router container by suffix/domain/image/port. Require a unique match. Record container ID/name/image/tag/digest/status/health/mounts/env NAMES only (never values).
4. Identify Coolify source of truth for this service: service DB/entity if safely discoverable; read only. Record workdir and exact current image pin. No write.
5. DB/data audit: list `/data/coolify/services/dwdbsvhv321uo2u42bzbnpsn/data` safely; locate SQLite DB, size, schemaVersion using read-only sqlite query; run `PRAGMA quick_check`; record entity/hash/count snapshots for key DB tables if discoverable. Never print secrets/API key values.
6. Create timestamped predeploy backup under the SAME service data tree in `backups/predeploy-v0.5.119-fork.16-<UTC>/` using SQLite `.backup` (or safe app-supported backup), plus relevant non-secret config metadata. Preserve owner/mode. Run `PRAGMA quick_check` against backup, sha256sum, size. This backup creation is authorized.
7. Read-only public smoke baseline: HTTPS/domain response status, login page, `/api/health` or known health endpoint; do not authenticate unless existing non-secret mechanism already available. Record.
8. Produce exact deployment command/procedure but DO NOT execute. Must preserve bind mount and sibling containers. If Coolify managed, prefer source-of-truth update over generated compose edit.

SAFETY
- No container restart/recreate, no compose up/down, no package install, no disk prune, no password/secret output.
- Every docker command must target exact suffix/name; broad inventory commands read-only allowed.
- If disk free <10GB or memory critically low, mark blocked.

ARTIFACT `.loop/tasks/T8-vps-preflight.result.md`:
SKILLS LOADED / STATUS done|blocked / TARGET / CAPACITY / CURRENT DEPLOYMENT / DB SNAPSHOT / BACKUP (absolute path+hash+quick_check) / BASELINE SMOKE / DEPLOY PLAN / BLOCKERS / EVIDENCE.
Artifact mandatory. End turn.

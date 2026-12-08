# C2 — Deploy 9router fork.19 to vps-kantor (production)

You are the DEPLOY worker. Another worker (C1) publishes the image; you deploy it.
Do NOT build. Do NOT push. Do NOT edit application source.

## Skill you MUST load FIRST (step 1 of your task)

Load the skill `remote-host-access-management` AND read its
`references/coolify-service-deploy.md` in full — that reference IS the procedure
for this task. State in your artifact which skills you loaded.

## Target

| Item | Value |
|---|---|
| SSH alias | `vps-kantor` → `72.61.141.230:22`, user `root`, key `~/.ssh/id_ed25519_growvia` |
| Host class | **PRODUCTION** — shared box, 46+ containers, other people's apps |
| Service UUID | `dwdbsvhv321uo2u42bzbnpsn` (Coolify `services.id=27`) |
| Container | `9router-dwdbsvhv321uo2u42bzbnpsn` (the ONLY one you may recreate) |
| Sibling (DO NOT TOUCH) | `headroom-dwdbsvhv321uo2u42bzbnpsn` |
| Workdir | `/data/coolify/services/dwdbsvhv321uo2u42bzbnpsn/` |
| Currently deployed | `teamdevfotre/9router:0.5.119-fork.18` |
| Target | `teamdevfotre/9router:0.5.119-fork.19` |
| Public endpoint | `http://9router.aidonext.com:20128` |

**C1 may still be building.** The image `0.5.119-fork.19` may not exist in Docker
Hub yet. Before anything else, poll for it (max ~30 min, sleep 60 between tries):

```bash
docker buildx imagetools inspect teamdevfotre/9router:0.5.119-fork.19
```

If it does not appear within 30 minutes, write `STATUS: blocked` in your artifact
with the last error output and end your turn. Do NOT build it yourself.

## Steps (in this order — each is a gate)

### 1. BEFORE snapshot

On the host, record and print:

```bash
ssh vps-kantor 'hostname; whoami; df -h /; free -h; docker ps -q | wc -l'
ssh vps-kantor 'docker ps --filter name=dwdbsvhv321uo2u42bzbnpsn --format "{{.Names}} {{.ID}} {{.Image}} {{.Status}}"'
ssh vps-kantor 'docker inspect 9router-dwdbsvhv321uo2u42bzbnpsn --format "{{json .Mounts}}"'
```

Record the sibling container IDs (headroom) and the total running-container count.

Read the image line out of ALL THREE compose copies BEFORE editing anything:

```bash
ssh vps-kantor "docker exec coolify-db psql -U coolify -d coolify -tAc \"select docker_compose_raw from services where id=27;\" | grep -n 'image:'"
ssh vps-kantor "docker exec coolify-db psql -U coolify -d coolify -tAc \"select docker_compose from services where id=27;\" | grep -n 'image:'"
ssh vps-kantor "grep -n 'image:' /data/coolify/services/dwdbsvhv321uo2u42bzbnpsn/docker-compose.yml"
```

Print all three. If they disagree, that is expected drift — normalise ALL of them
to fork.19.

### 2. BACKUP the database (mandatory, before recreate)

The app schema version does not change (13 → 13), so the in-container auto-backup
will NOT run. Create it by hand from the HOST, with a PLAIN path (not a URI):

```bash
ssh vps-kantor 'D=/data/coolify/services/dwdbsvhv321uo2u42bzbnpsn;
  mkdir -p $D/data/db/backups/predeploy-v0.5.119-fork.19-$(date -u +%Y%m%d-%H%M%S);
  sqlite3 $D/data/db/data.sqlite ".backup $D/data/db/backups/predeploy-v0.5.119-fork.19-$(date -u +%Y%m%d-%H%M%S)/data.sqlite"'
```

Because the timestamp is computed twice above, do it in ONE shell with a variable.
Then verify the artefact yourself: byte size, `sha256sum`, `PRAGMA quick_check` on
the COPY, and the row counts of apiKeys / providerConnections / combos /
teamMembers. Also record `PRAGMA quick_check` and the `_meta` row of the LIVE db.
Print all of it.

### 3. Pull the image on the host and verify the digest

```bash
ssh vps-kantor 'docker pull teamdevfotre/9router:0.5.119-fork.19'
ssh vps-kantor 'docker image inspect teamdevfotre/9router:0.5.119-fork.19 --format "{{index .RepoDigests 0}} {{.Architecture}} {{index .Config.Labels \"org.opencontainers.image.version\"}}"'
```

The version label must read `0.5.119-fork.19`. The digest must equal the digest
C1 published (read it from `.loop/tasks/C1-image-fork19.result.md` — it should
already exist on disk).

### 4. Update the Coolify source of truth

Follow `references/coolify-service-deploy.md` §2 exactly: a PHP script that
bootstraps the Laravel app INSIDE the `coolify` container, asserts
`substr_count(...) === 1` for each field it edits, replaces only the image pin in
BOTH `docker_compose_raw` and `docker_compose`, saves the model, then calls
`instant_remote_write_file($service->server, $service->workdir().'/docker-compose.yml', $service->docker_compose)`.

Copy the script in as `/var/www/html/updater.php` (NOT in /tmp — the autoloader is
not in scope outside the app root), run it, then DELETE it from both the host and
inside the container (`docker exec --user 0:0 coolify rm -f /var/www/html/updater.php`).
It is web-reachable; leaving it behind is a vulnerability. Verify the removal.

Readback: workdir compose grep, `docker compose config --images` (must show
fork.19 for 9router and the UNCHANGED headroom pin), and the two stored compose
fields each containing fork.19 exactly once and fork.18 zero times.

Save a timestamped copy of the previous workdir compose
(`docker-compose.yml.bak-before-fork19-<ts>`).

### 5. Recreate EXACTLY one service

```bash
ssh vps-kantor 'cd /data/coolify/services/dwdbsvhv321uo2u42bzbnpsn && docker compose up -d --no-deps --pull never 9router'
```

Never `down`. Never `--pull`. Never name the headroom service.

### 6. Re-apply the runtime patch (MANDATORY)

Image replacement restores `/app` from the image, so in-container patches are
gone. The service workdir has the idempotent script:

```bash
ssh vps-kantor 'sh /data/coolify/services/dwdbsvhv321uo2u42bzbnpsn/patch-9router-thinking.sh; echo "patch exit=$?"'
```

Capture the exit code and the number of files patched. Confirm the container ID
did NOT change after the patch (the script restarts, it does not recreate).

### 7. Verify the deployed bundle contains the fix

The fix makes the claude→openai usage translator emit `cached_tokens` /
`prompt_tokens_details` instead of the exclusive `cache_read_input_tokens` field.
The production bundle is minified — grep the COMPILED form, not source
identifiers:

```bash
ssh vps-kantor 'docker exec 9router-dwdbsvhv321uo2u42bzbnpsn sh -lc "
  grep -rl \"prompt_tokens_details\" /app/.next/server | head -5"'
```

Compare against the same grep on the OLD image if you can still pull it locally —
but the decisive check is the AFTER state, plus the live behavioural proof in
step 8. Print the file paths and matched snippets.

### 8. Live behavioural proof (this is the real acceptance gate)

Send ONE streamed request through the public endpoint and read the usage back.
Use the API key from the environment (never print it):

```bash
cd /home/kennyh/Documents && set -a && . ~/.hermes/.env && set +a
curl -sS -N https://9router.aidonext.com/v1/chat/completions \
  -H "Authorization: Bearer $HERMES_CUSTOM_9ROUTER_AIDONEXT_COM_API_KEY" \
  -H 'Content-Type: application/json' \
  -d '{"model":"mmg/MiniMax-M3.1-Flash","stream":true,"max_tokens":8,
       "messages":[{"role":"system","content":"Reply OK."},
                   {"role":"user","content":"reply OK"}]}'
```

Print the usage block you receive. Then check what the router recorded:

```bash
ssh vps-kantor 'cd /data/coolify/services/dwdbsvhv321uo2u42bzbnpsn/data/db && sqlite3 -header data.sqlite "
  select endpoint, promptTokens p,
         json_extract(tokens,\"\$.cached_tokens\") ct,
         round(100.0*json_extract(tokens,\"\$.cached_tokens\")/max(promptTokens,1),2) hit_pct,
         round(cost,6) cost, timestamp
  from usageHistory where provider=\"minimax-code-global\"
  order by rowid desc limit 5;"'
```

The ACCEPTANCE criterion: for a request with a large cached prefix, `hit_pct`
must be ~99%, NOT ~50%. Before the fix every minimax row sat at 0.499–0.500
(pinned). If the newest rows still read 0.5, the fix did NOT take effect — write
`STATUS: blocked` with the evidence and DO NOT keep the new image deployed; roll
back to fork.18 (step 9) and report.

Do the live check with a request big enough to have a cacheable prefix (repeat a
long system prompt so the second turn hits the cache). Two turns of the same
prefix is enough.

### 9. Authenticated smoke (no credential leakage)

Follow `references/coolify-service-deploy.md` §5: build the login body INSIDE the
container with node, `docker cp` it out, curl with a `mktemp` cookie jar, never
print the password or the cookie. Verify `/api/health` → 200 `{"ok":true}`,
`/login` → 200, and `/dashboard/endpoint` → 200 with the session cookie.

### 10. AFTER snapshot + sibling invariants

- Live DB: `PRAGMA quick_check`, `_meta` row, row counts of apiKeys /
  providerConnections / combos / teamMembers / usageHistory / fallbackEvents.
  Config tables MUST be exactly unchanged. usageHistory/fallbackEvents will grow
  — that is live traffic, not corruption; state it plainly with the delta.
- Sibling container IDs before vs after (headroom must be IDENTICAL).
- Total running container count before vs after (must be equal).
- `docker logs --since 5m` on the new container: count lines matching
  error|fatal|unhandled|migration — print the count (expected 0) and the boot
  line (`Next.js ... Ready`).

### 11. Rollback (only if a gate fails)

Re-pin all three compose copies back to `0.5.119-fork.18` (same Eloquent
procedure), recreate only the 9router service, re-apply the patch, and report
`STATUS: blocked` with the rollback evidence. The fork.18 image is still on the
host, so rollback needs no network.

## Acceptance criteria

- `SKILLS LOADED:` names `remote-host-access-management`.
- The new container's `Config.Image` is `teamdevfotre/9router:0.5.119-fork.19`
  and its digest matches C1's published digest.
- The DB backup exists on disk with size, sha256, `quick_check=ok`, and printed
  row counts.
- All THREE compose copies read fork.19; `docker compose config --images` shows
  fork.19 + unchanged headroom.
- The patch script exited 0.
- The live behavioural proof shows `hit_pct` ≈ 99 for a cached minimax request
  (NOT 50). Print the raw numbers.
- Authenticated smoke: health 200, login 200, dashboard 200.
- Sibling IDs unchanged, container count unchanged, config table counts unchanged.
- The temp PHP updater is deleted from host AND container (print the check).

## Artifact contract

Write `/home/kennyh/Documents/9router/.loop/tasks/C2-deploy-fork19.result.md`:

```
STATUS: done | blocked
SKILLS LOADED: <names>
FILES CHANGED: <paths>
SUMMARY: <3-6 lines>
EVIDENCE:
  <before snapshot, backup path+sha+quick_check, digests before/after,
   three compose readbacks, patch exit code, bundle grep with paths+snippets,
   live usage block + hit_pct table, smoke codes, before/after counts,
   sibling IDs, log error count, cleanup checks>
NOTES: <anything the orchestrator must know>
```

Then end your turn. The artifact is the deliverable.

## Pitfalls

- This is PRODUCTION with 46 other containers. Never `docker compose down`,
  never `--pull`, never touch a sibling service, never prune.
- Never print the API key, the dashboard password, or a session cookie.
- The PHP updater in the coolify container's web root MUST be deleted afterwards.
- `sqlite3 "file:...?mode=ro" ".backup ..."` silently writes NOTHING — pass a
  plain path to `.backup`, then verify size/sha/quick_check yourself.
- The image may not exist yet when you start — poll for it, and if it never
  appears in 30 minutes, report blocked rather than building it yourself.

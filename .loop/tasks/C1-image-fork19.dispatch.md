# C1 — Build & publish 9router fork.19 (cache double-count fix)

You are a release worker on a production-bound fork of 9router. Work ONLY inside
`/home/kennyh/Documents/9router`. Do not touch any other repo.

## Skill you MUST load FIRST (step 1 of your task)

Load the skill `remote-host-access-management` (read its
`references/coolify-service-deploy.md` only for context — you are NOT deploying,
another worker owns that). State in your artifact which skills you loaded.

## Goal

Build and publish a Docker image that carries ONE upstream fix: the claude→openai
stream translation double-counts the prompt cache, which inflated cost ~2x on every
streamed request from a claude-format provider (minimax-code-global).

The fix is already committed on branch `feat/roadmap-modules` as commit
`7ef036fb` ("fix(usage): stop double-counting cache in claude->openai stream
translation"). It cherry-picks CLEANLY onto the currently deployed tag
`v0.5.119-fork.18` (already verified: no conflict).

The deployed production image is `teamdevfotre/9router:0.5.119-fork.18`.

## Files you OWN (you may edit)

- `package.json`          (version field only → `0.5.119-fork.19`)
- `cli/package.json`      (version field only → `0.5.119-fork.19`)
- `.loop/tasks/C1-image-fork19.result.md` (your artifact)

## Files you MUST NOT touch

- `open-sse/**`, `src/**`, `tests/**` — the fix is already committed; if you think
  a source change is needed, STOP and write BLOCKED in the artifact instead.
- `docker-compose.yml` on any host, `.env` files, any database, any container
  other than the throwaway local build containers.
- `.loop/tasks/*` other than your own artifact.
- Do NOT `git push`, do NOT create a git tag, do NOT `git commit` the version bump
  on top of the release branch — the orchestrator handles git.

## Steps

1. Load the skill. Report `SKILLS LOADED:` in the artifact.
2. Create the release branch from the deployed tag and cherry-pick the fix:

   ```bash
   cd /home/kennyh/Documents/9router
   git checkout -b release/fork.19 v0.5.119-fork.18
   git cherry-pick 7ef036fb
   ```

   Verify the cherry-pick applied cleanly: `git log --oneline -2` shows the fix on
   top of the tag, and `git status --porcelain` shows only the two version files
   once you edit them.

3. Bump the version in `package.json` and `cli/package.json` to `0.5.119-fork.19`.
   Nothing else in those files.

4. Build the image (this takes a while — the Next.js production build). Use
   buildx with an explicit platform so the digest is verifiable:

   ```bash
   cd /home/kennyh/Documents/9router
   docker buildx build --platform linux/amd64 \
     --build-arg APP_VERSION=0.5.119-fork.19 \
     -t teamdevfotre/9router:0.5.119-fork.19 \
     --load . 2>&1 | tee .loop/scratch/c1-build.log
   ```

   If `--load` is rejected by your buildx setup, drop `--load` and use
   `--push` in step 5 instead — but say which one you used in the artifact.

5. Push to Docker Hub (the production registry — do NOT switch to ghcr):

   ```bash
   docker push teamdevfotre/9router:0.5.119-fork.19
   ```

   Record the pushed digest. Verify it from the registry:

   ```bash
   docker buildx imagetools inspect teamdevfotre/9router:0.5.119-fork.19
   ```

   The amd64 platform manifest digest and the index digest must match what the
   build printed.

6. Prove the FIX IS IN THE IMAGE. The production bundle is minified, so grep for
   the COMPILED form, not the source identifiers. The fix makes the translator
   emit `cached_tokens` on the usage object. Verify with a throwaway container
   (do NOT touch the production host, do NOT mount any production data):

   ```bash
   cid=$(docker create teamdevfotre/9router:0.5.119-fork.19)
   docker cp $cid:/app/.next/server ./loop-c1-bundle
   docker rm $cid
   grep -rl "cache_read_input_tokens" loop-c1-bundle | head -5
   ```

   Then confirm the bundle does NOT contain the old double-counting pattern. The
   old code had a `cache_read_input_tokens` assignment inside the same usage
   object literal that also set `prompt_tokens`; the new code sets `cached_tokens`
   and `prompt_tokens_details`. Report the concrete grep hits (file + the matched
   snippet) for both shapes — a marker present in the OLD image but absent in the
   NEW one is the real proof. Compare against the locally available
   `teamdevfotre/9router:0.5.119-fork.18` image the same way.

   Clean up `loop-c1-bundle` afterwards.

7. Also confirm the image is runnable and healthy locally, without touching
   production: start a throwaway container on an unused local port with a
   TEMPORARY data dir under `/home/kennyh/Documents/9router/.loop/scratch/c1-data/`,
   wait for readiness, then `curl` the health endpoint and the login page. Record
   both status codes. Then remove the container AND the temp data dir.

   ```bash
   docker run -d --name c1-smoke -p 21999:20128 \
     -v /home/kennyh/Documents/9router/.loop/scratch/c1-data:/app/data \
     teamdevfotre/9router:0.5.119-fork.19
   sleep 15
   curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:21999/api/health
   curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:21999/login
   docker rm -f c1-smoke
   ```

8. Report the artifact.

## Acceptance criteria (the orchestrator checks these, so make them verifiable)

- `SKILLS LOADED:` names `remote-host-access-management`.
- The image `teamdevfotre/9router:0.5.119-fork.19` exists locally AND in Docker Hub.
- The registry digest is quoted and matches the build output.
- The bundle marker comparison is printed with file paths and matched snippets,
  showing the OLD pattern gone from fork.19 and present in fork.18.
- Local smoke: `/api/health` → 200 `{"ok":true}` and `/login` → 200, on a
  throwaway container that has been removed.
- The container `c1-smoke` and the temp data dir are gone (print the check).

## Artifact contract

Write `/home/kennyh/Documents/9router/.loop/tasks/C1-image-fork19.result.md`:

```
STATUS: done | blocked
SKILLS LOADED: <names>
FILES CHANGED: <paths>
SUMMARY: <3-6 lines>
EVIDENCE:
  <build exit code, build digest, push digest, registry inspect output,
   bundle marker greps with file paths + snippets, smoke status codes,
   cleanup confirmation>
NOTES: <anything the orchestrator must know>
```

Then end your turn so the pane becomes done/idle. The artifact is the deliverable
— prose in the TUI is not.

## Pitfalls

- Never `docker push` to ghcr for this task; production is pinned to Docker Hub.
- Never run `docker compose up` on any host; you only build and smoke locally.
- Keep every scratch path inside `/home/kennyh/Documents/9router/.loop/scratch/`
  (writing to `/tmp` trips a permission prompt on some panes).
- If the build fails, do NOT retry more than twice; capture the real compiler
  error into the artifact and mark STATUS: blocked.

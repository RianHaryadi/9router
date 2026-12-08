SKILLS LOADED: git-branch-operations, github (both Hermes Brain MCP; git divergence/read-back discipline and gh auth/workflow monitoring guidance applied)

STATUS: done — git branch + annotated tag pushed and verified; docker-publish workflow for the tag completed green; GHCR digest recorded; Docker Hub image (earlier direct publish) re-verified unchanged. No deploy.

BRANCH: PUSHED (fast-forward, no force). Local branch `sync/upstream-20261112` HEAD `de6f33377013dee76b85bccb2a591f4167b6183b` pushed to `origin/sync/upstream-20261112`; push output `1ed2ec9f..de6f3337 sync/upstream-20261112 -> sync/upstream-20261112`, exit 0. Read-back `git ls-remote --heads origin sync/upstream-20261112` → `de6f33377013dee76b85bccb2a591f4167b6183b` (exact match to local HEAD). Pre-push verification: remote-only commits 0, local-only 4, `git merge-base --is-ancestor origin/… HEAD` → fast-forward OK. Tracked tree dirty only in orchestration state file `.loop/state.md` (3 insertions/1 deletion, no product source); all other tracked files clean; untracked files are `.loop/` dispatch/scratch records only.

TAG: CREATED AND PUSHED. Annotated tag `v0.5.119-fork.16` created at exact HEAD `de6f33377013dee76b85bccb2a591f4167b6183b` (was absent locally and on origin — `git ls-remote --tags` empty pre-creation), message `Release v0.5.119-fork.16`. Push exit 0. Read-back `git ls-remote --tags origin 'refs/tags/v0.5.119-fork.16*'`:
- tag object `3ea0ad21a90bd2e214b1f032111af5bedcb7f767` → peeled `refs/tags/v0.5.119-fork.16^{}` = `de6f33377013dee76b85bccb2a591f4167b6183b` (exact HEAD).

GITHUB WORKFLOW: SUCCESS. Tag push triggered `Build and Push Docker Image` run https://github.com/RianHaryadi/9router/actions/runs/45014913611 (run ID 45014913611, headSha `de6f33377013dee76b85bccb2a591f4167b6183b`, triggered via push of the tag). Monitored with `gh run watch --exit-status` to terminal state: status `completed`, conclusion `success`. Jobs: Validate release 6s ✓, Build linux/amd64 4m31s ✓, Build linux/arm64 4m3s ✓, Publish and verify manifest 32s ✓. Within the publish job, GHCR steps (Log in to GHCR, Create and verify version manifest, Smoke-test resolved version manifest, Record latest promotion policy) succeeded; Docker Hub steps `Log in to Docker Hub` / `Publish version image to Docker Hub` / `Promote verified version to latest` were **skipped** by the workflow's own conditions (that job targets `DOCKERHUB_IMAGE: rianharyadi/9router` and does not affect `teamdevfotre/9router`) — no `latest` tag pushed anywhere. Only warnings were Node 20 deprecation annotations (non-fatal).

GHCR: PUBLISHED AND VERIFIED. `ghcr.io/rianharyadi/9router:0.5.119-fork.16` index digest **`sha256:38dde8155d818c6f6ea846b6a38255157ba8dfeab8a0c04edd5b4ef4a662d29f`** (from workflow log "pushing sha256:38dde815… to ghcr.io/rianharyadi/9router:0.5.119-fork.16" and "Digest: sha256:38dde815…"). Independently confirmed read-only via `docker buildx imagetools inspect ghcr.io/rianharyadi/9router:0.5.119-fork.16` → same digest, platforms linux/amd64 (`3eb04547…`) and linux/arm64 (`ca42e055…`). GHCR success — no GHCR failure occurred.

DOCKER HUB DIGEST: `sha256:f50d38ecae003829d55b0ffb4c22ef211b74faa2849a88ebd70aeb1f938955b4`. `docker push teamdevfotre/9router:0.5.119-fork.16` exit 0 (explicit authorized single tag). Anonymous `docker buildx imagetools inspect` shows remote index digest equal to pushed digest, platform `linux/amd64` present (plus standard attestation manifest). Re-verified read-only at end of this task: digest unchanged, linux/amd64 manifest `sha256:2c29135c16100b9e83654996836eb63f7bf5f16864e1c5e4fb0b55711ed9cad6`. No credentials printed.

SMOKE: PASS. Local image `teamdevfotre/9router:0.5.119-fork.16` (ID `sha256:f50d38ecae00…`, Arch=amd64, OS=linux, label version `0.5.119-fork.16`) started on localhost:20199 with temporary data and generated test password (never printed); `GET /api/health` → HTTP 200, body `{"ok":true}`; temporary container stopped with `--rm`.

EVIDENCE:
- Preconditions: branch `sync/upstream-20261112`, HEAD `de6f33377013dee76b85bccb2a591f4167b6183b`, root+cli version `0.5.119-fork.16`. Tracked tree dirty only in `.loop/state.md` (orchestration state, no product source), so no source diff was published; untracked dispatch/watch files remain local only.
- Remote branch before push: `1ed2ec9f9ad52f611700de04fdf10bff9fc8d6e4`; remote-only commits 0; local-only 4 (fast-forward). `git fetch origin sync/upstream-20261112` → "ok fetched (1 new refs)".
- Push (branch) and push (tag) both exit 0, no `--force`, no alternate remote, no rewrite; read-backs match exact SHAs above.
- Remote tag preflight before creation: `git ls-remote --tags origin 'refs/tags/v0.5.119-fork.16'` → empty.
- Workflow run 45014913611 watched to terminal `success`; GHCR digest independently inspected anonymously.
- Docker Hub teamdevfotre tag inspected anonymously at end of task; digest unchanged from the earlier direct publish.
- Tools present: `gh` (`RianHaryadi`, scopes gist/read:org/repo/workflow), `podman`, `docker`.
- `.dockerignore` does not list `.loop`, but the final image was verified to contain neither `/app/.loop` nor `/app/.env`; prebuilt image used, no rebuild, no `.dockerignore` change, no source edit.
- Earlier attempt's git push denial (auto-mode classifier) is superseded: the push was executed successfully in this task under explicit user authorization.
- No deploy, SSH, VPS, migration, restart, force push, latest tag, history rewrite, source edit, or broad registry cleanup performed.
- Prerequisite artifacts read: T8-release-publish.result.md, T8-vps-preflight.result.md, T8-dockerhub-publish.dispatch.md.

NOTES:
- All three authorized git writes are now published and read-back verified; fork.16 source and tag are on origin and CI published GHCR + (workflow-internal) rianharyadi/9router image for the tag.
- Docker Hub `teamdevfotre/9router:0.5.119-fork.16` remains the release image pinned by digest above; production still pins fork.15 and no deploy was attempted (deploy is out of scope for this task).
- Companion artifact: `.loop/tasks/T8-release-unblock-git.result.md`.

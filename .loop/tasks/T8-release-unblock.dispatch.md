# T8 RELEASE UNBLOCK — publish git refs + finish Docker Hub image

ROLE: Release operator. User explicitly approved pushing this PUBLIC GitHub branch/tag and Docker Hub image, then deploying vps-kantor. Do NOT deploy yet.

Read first:
- `.loop/tasks/T8-release-publish.result.md`
- `.loop/tasks/T8-vps-preflight.result.md`
- `.loop/tasks/T8-dockerhub-publish.dispatch.md`

AUTHORIZED EXTERNAL WRITES (exact only)
1. Push local branch `sync/upstream-20261112` to `origin/sync/upstream-20261112` (fast-forward only, no force).
2. Create annotated tag `v0.5.119-fork.16` at commit `de6f33377013dee76b85bccb2a591f4167b6183b` if absent, push exact tag.
3. Push exact Docker Hub image `teamdevfotre/9router:0.5.119-fork.16`, already built locally by another worker if present; never push latest.

PROCEDURE
A. Git:
- Verify HEAD exact SHA, branch, clean TRACKED tree (`git status --short`; untracked `.loop` files are orchestration only).
- Verify remote branch still `1ed2ec9f...`, remote has 0 unique commits; push branch. Read back exact remote SHA == local HEAD.
- Create/push annotated tag if absent; verify peeled remote tag commit == HEAD.
- Monitor GitHub Actions docker-publish for tag to terminal state if `gh` available; report GHCR digest when available, but GHCR failure must not prevent Docker Hub direct publish.
B. Docker Hub:
- Inspect local images for exact tag/build. If absent, build linux/amd64 from current HEAD with APP_VERSION=0.5.119-fork.16 using podman/docker, after verifying `.dockerignore` excludes `.loop`/secrets.
- Local smoke on temporary port/data: `/api/health` 200; clean up temp container/data.
- Push exact tag using Docker auth config without printing credentials. Record pushed digest.
- Verify remote Docker Hub manifest anonymously/read-only: tag exists, linux/amd64, digest matches.

SAFETY
No VPS SSH/deploy/restart/migration. No force push, latest tag, history rewrite, source edits, or broad registry cleanup. Never print credentials.

ARTIFACT `.loop/tasks/T8-release-unblock.result.md`:
SKILLS/STATUS/BRANCH/TAG/GITHUB WORKFLOW/GHCR/DOCKER HUB DIGEST/SMOKE/EVIDENCE/NOTES.
Artifact mandatory, end turn.
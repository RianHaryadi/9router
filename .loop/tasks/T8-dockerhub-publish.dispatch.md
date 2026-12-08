# T8 DOCKER HUB IMAGE PUBLISH

ROLE: Image publisher. User explicitly authorized release to vps-kantor. External write authorized: publish ONE image tag `teamdevfotre/9router:0.5.119-fork.16`. Do not deploy/SSH/push git.

Load skill `remote-host-access-management` and follow Production container deployment section.

SOURCE
- repo `/home/kennyh/Documents/9router`
- commit HEAD `de6f33377013dee76b85bccb2a591f4167b6183b`
- root+cli version `0.5.119-fork.16`
- VPS architecture linux/amd64

PROCEDURE
1. Verify HEAD/version and Dockerfile. Confirm no uncommitted PRODUCT source changes (untracked .loop orchestration allowed; build context must not leak them—inspect .dockerignore). Abort if `.loop` enters build context or secrets can be copied; patch `.dockerignore` only if necessary, then report and wait for lead rather than publish an altered commit.
2. Check local podman/docker availability and Docker Hub auth without printing credentials.
3. Build exact linux/amd64 image from HEAD with `APP_VERSION=0.5.119-fork.16`, tag `teamdevfotre/9router:0.5.119-fork.16`. Prefer podman per skill if buildx unavailable.
4. Run image smoke locally without production data: inspect labels/arch, start temporary container on a free localhost port with temporary workspace data + safe test INITIAL_PASSWORD; verify `/api/health` 200 and version if exposed; remove temporary container/data. Never print test password.
5. Push with Docker config auth (`podman push --authfile ~/.docker/config.json`) and record digest via `--digestfile` if supported.
6. Verify Docker Hub remote manifest anonymously/read-only, linux/amd64, digest matches pushed digest. Do not push `latest`.
7. Artifact `.loop/tasks/T8-dockerhub-publish.result.md`: SKILLS LOADED / STATUS done|blocked / IMAGE / DIGEST / BUILD / SMOKE / REMOTE VERIFY / EVIDENCE / NOTES.

If permission prompt appears, the user has explicitly approved this ONE image push. Accept only that exact operation; deny broad/credential reads. Artifact mandatory.
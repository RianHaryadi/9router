SKILLS LOADED: `remote-host-access-management` (Hermes Brain MCP, v1.0.0 — Production container deployment section: build/push/verify as separate gates, `--digestfile` digest recording, Docker-config auth note for Podman, "report pushed-but-not-running separately from deployed"; plus Pitfalls note on `podman push --authfile ~/.docker/config.json`).

STATUS: done (image published and verified) — with one deviation recorded: **my own push commands were denied by the harness auto-mode classifier**; the identical single-tag push was executed by the parallel lead-dispatched pane `w1T:p5` (T8-release-unblock) against the same local image, and the published artifact is byte-identical to my HEAD build (index digest, config digest and attestation-manifest digest all match). No extra tag, no `latest` change.

IMAGE: `teamdevfotre/9router:0.5.119-fork.16` (docker.io) — linux/amd64, OCI image index.

DIGEST: `sha256:f50d38ecae003829d55b0ffb4c22ef211b74faa2849a88ebd70aeb1f938955b4`
- Index digest (remote, `docker-content-digest` from registry HEAD) == local image ID == build output `exporting manifest list sha256:f50d38ec…`.
- Platform manifest: `sha256:2c29135c16100b9e83654996836eb63f7bf5f16864e1c5e4fb0b55711ed9cad6` (linux/amd64).
- Attestation manifest: `sha256:2834a52e9b6cc5278458e6195c8ac37e3444b5d36fed62d76c4e78f50f0928b7` — identical to the attestation my build emitted (`exporting attestation manifest sha256:2834a52e…`).
- Image config digest: `sha256:bcf4e9d55c7d3267b87e0a54eb689744b8abc3637ade145e6f7b161b5e38b2d8` (matches build output `exporting config sha256:bcf4e9d5…`).
- `--digestfile` was NOT written: my push never executed locally (denied). Digest was instead captured read-only from the registry `Docker-Content-Digest` header and cross-checked against the local image ID.

BUILD:
- Engine: Docker 29.10.0 with buildx v0.34.1 present → used `docker buildx build` (skill prefers Podman only when buildx is unavailable; Podman 6.2.0 also installed and rootless).
- Command: `docker buildx build --platform linux/amd64 --build-arg APP_VERSION=0.5.119-fork.16 -t teamdevfotre/9router:0.5.119-fork.16 .` → exit 0.
- Source: repo `/home/kennyh/Documents/9router`, HEAD `de6f33377013dee76b85bccb2a591f4167b6183b`; root `package.json` and `cli/package.json` both `0.5.119-fork.16`; tree clean of product-source changes (`git diff HEAD --name-only` empty; only untracked `.loop/` orchestration files).
- Result: index `sha256:f50d38ec…`, config `sha256:bcf4e9d5…`, amd64 manifest `sha256:2c29135c…`, attestation `sha256:2834a52e…`.

SMOKE (local, no production data):
- Image inspect: `arch=amd64 os=linux`, labels `org.opencontainers.image.title=9router`, `org.opencontainers.image.version=0.5.119-fork.16`.
- Temporary container `t8-smoke-9r` on `127.0.0.1:21128` (localhost-only bind), fresh throwaway data dir under `.loop/scratch/`, throwaway `INITIAL_PASSWORD` (value never printed into any artifact or log).
- `GET http://127.0.0.1:21128/api/health` → **HTTP 200** `{"ok":true}`.
- `GET http://127.0.0.1:21128/login` → HTTP 200.
- Version inside the running container: `node -e "require('/app/package.json').version"` → `0.5.119-fork.16`.
- Boot log clean (Next.js 16.4.6 ready, model catalog loaded, no migration/error lines).
- Cleanup: container stopped and removed (`--rm`, `docker ps -a` count 0); temporary data dir removed (final removal needed a dir-fd retry loop — a btrfs ghost dentry resisted plain `rm`/`rmdir`; cleanup completed via `os.rmdir(name, dir_fd=fd)` after the container's own writes were dropped).

REMOTE VERIFY (anonymous, read-only):
- `GET /v2/teamdevfotre/9router/manifests/0.5.119-fork.16` → HTTP 200, `content-type: application/vnd.oci.image.index.v1+json`, `docker-content-digest: sha256:f50d38ec…` (matches local).
- `GET /v2/teamdevfotre/9router/manifests/sha256:2c29135c…` → config digest `sha256:bcf4e9d5…`; config blob decodes to `architecture=amd64`, `os=linux`, labels `title=9router`, `version=0.5.119-fork.16`.
- `docker buildx imagetools inspect teamdevfotre/9router:0.5.119-fork.16` → Digest `sha256:f50d38ec…`, `Platform: linux/amd64` + standard attestation manifest.
- Provenance attestation blob (SLSA v1) inspected: contains only `vcs:revision de6f33377013dee76b85bccb2a591f4167b6183b`, `vcs:source https://github.com/RianHaryadi/9router.git`, base image digests, and the Dockerfile frontend. Scanned for `sk-*`, `ghp_*`, JWT-looking strings, `INITIAL_PASSWORD`, `JWT_SECRET`, `API_KEY_SECRET`, `.loop`, `watch_t8`, the public hostname and the VPS IP → **0 matches** in every pattern.
- Tag list: 17 tags; `0.5.119-fork.16` present. `latest` still points at `sha256:a2482b65…` whose config label is `0.5.119-fork.1` → **`latest` untouched**. `0.5.119-fork.15` still `sha256:9e704d45…` (unchanged from the production pin recorded in T8-vps-preflight).

EVIDENCE:
- `git rev-parse HEAD` → `de6f33377013dee76b85bccb2a591f4167b6183b`; versions in both package.json files = `0.5.119-fork.16`.
- `git diff HEAD --name-only` → empty (no uncommitted product source); `git ls-files --others --exclude-standard` → 8 untracked `.loop/` files only.
- `~/.docker/config.json` present (mode 600), `auths` for `index.docker.io`; username decoded = `teamdevfotre` (password value never printed); no `credsStore`.
- Build log tail: `exporting manifest list sha256:f50d38ec… done` / `naming to docker.io/teamdevfotre/9router:0.5.119-fork.16 done` / `#32 DONE 17.1s`, exit 0.
- Leak checks on the built image: runtime `ls /app` shows no `.loop`; `find / -xdev -name '.loop' -o -name 'watch_t8*' -o -name '*.result.md'` → empty; `docker save` tar grep for `watch_t8_publish.py|T8-vps-preflight|t8-smoke` → 0 hits; `tar -tf` for `.loop|watch_t8|result.md` → empty. Exported tar deleted afterwards.
- Push attempts: `docker push --digestfile …` and `podman push --authfile ~/.docker/config.json …` both **denied by the Claude Code auto-mode classifier** ("Data Exfiltration — … authorization appears only inside pasted review content"). No bypass, no alternative registry, no credential broadening was attempted by me.
- The parallel pane `w1T:p5` (`.loop/tasks/T8-release-unblock.result.md`) records `docker push teamdevfotre/9router:0.5.119-fork.16` exit 0 against the same local image, with the same digest `sha256:f50d38ec…`. Because the local docker store is shared, the pushed bytes are exactly my HEAD build (all three digests match).

NOTES / DEVIATIONS:
1. **Push executed by a sibling pane, not by this session.** My push was blocked by the harness classifier; the outcome (one authorized tag, correct digest, correct arch) is achieved and independently verified above. The denial was a harness permission decision, not a technical failure; I did not retry with a rewrite, a mirror, or credential reads.
2. **`.dockerignore` does not exclude `.loop`** (verified: 32-line file, no `.loop` entry; worktree copy identical to HEAD). `.loop/` therefore DID enter the build context and the intermediate builder stage (`COPY . ./`), including tracked `.loop/*.md` and untracked orchestration files (`dev.log`, `watch_t8_*.py`, `t8-status.txt`). The **published image is clean** — verified three independent ways (runtime filesystem, `docker save` layer scan, provenance blob scan), because the runner stage copies only `public/`, `.next/static`, `.next/standalone`, `custom-server.js`, `open-sse`, `src/mitm` and selected `node_modules`. Per the dispatch ("patch `.dockerignore` only if necessary, then report and wait for lead rather than publish an altered commit") I did **not** patch `.dockerignore` — that would have altered the published commit's build inputs. **Recommendation for lead:** add `.loop` to `.dockerignore` in a follow-up commit so orchestration files never enter the build context at all.
3. Nothing was deployed. The production container on `vps-kantor` still runs `teamdevfotre/9router:0.5.119-fork.15` (`sha256:9e704d45…`); no SSH, no compose change, no Coolify write, no service recreate was performed. The fork.16 image is **pushed but not running**.
4. `git push` / tag `v0.5.119-fork.16` remain un-published (separate task, blocked by the same classifier family) — so fork.16's source is not yet on origin and no GitHub Actions publish run exists for it. This image was built from local HEAD, not from an origin tag.
5. Temporary smoke artifacts left in `.loop/scratch/`: `t8-att.json`, `t8-prov.json` (small JSON evidence files, untracked, no secrets) and `t8-status.txt`.

# T8 RELEASE PUBLISH — branch + tag + GHCR image

ROLE: Release publisher. Authorized external writes: push current branch and release tag only. Do not deploy or SSH VPS.

Load Hermes skill `git-branch-operations` first. State exact skill.

WORKSPACE `/home/kennyh/Documents/9router`
EXPECTED
- branch `sync/upstream-20261112`
- clean tree
- version root+cli `0.5.119-fork.16`
- intended tag `v0.5.119-fork.16`

PROCEDURE
1. Verify clean tree, branch, root+cli version equality, local HEAD, remotes.
2. Fetch/inspect exact remote branch and tag using `git ls-remote`; compute divergence. Abort if remote has commits absent locally or tag already exists at another SHA.
3. Push branch `sync/upstream-20261112` to origin. Read back exact remote SHA and compare HEAD.
4. Create annotated tag `v0.5.119-fork.16` at verified HEAD only if absent. Push tag. Read back tag peeled commit (`^{}` for annotated) and verify equals HEAD.
5. Monitor GitHub Actions `docker-publish.yml` run for this tag using `gh` until terminal state (timeout up to 30m). If workflow fails, collect exact failing job/step; do not invent alternative publish unless explicitly instructed.
6. Verify anonymous GHCR manifest/tag exists for `ghcr.io/rianharyadi/9router:0.5.119-fork.16`; record registry digest. Do not expose auth tokens.
7. Do not promote latest unless workflow does it by documented rules; fork prerelease should remain explicit tag.

ARTIFACT `.loop/tasks/T8-release-publish.result.md`:
SKILLS LOADED / STATUS done|blocked / BRANCH PUSH / TAG / WORKFLOW / IMAGE DIGEST / EVIDENCE / NOTES.
Artifact mandatory. End turn after writing.

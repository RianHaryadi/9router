STATUS: blocked
SKILLS LOADED: remote-host-access-management (SKILL.md + references/coolify-service-deploy.md read for context only; no deploy performed)
FILES CHANGED: package.json (version only), cli/package.json (version only), .loop/tasks/C1-image-fork19.result.md (this artifact). No source, tests, compose, env, DB, or container changes outside throwaway local build/smoke containers.

SUMMARY:
Created release/fork.19 from v0.5.119-fork.18 (55d1f726) and cleanly cherry-picked 7ef036fb as 97ad7b57. Bumped both version fields to 0.5.119-fork.19; git diff is exactly 2 files / 2 lines. Built linux/amd64 image locally with buildx --load (exit 0) and label version verified. Bundle comparison proves the compiled double-count pattern is present in fork.18 and absent in fork.19, with the new cached_tokens / prompt_tokens_details shape present. Local throwaway smoke passed (/api/health 200 {"ok":true}, /login 200) and all scratch artifacts were removed.
BLOCKER: `docker push teamdevfotre/9router:0.5.119-fork.19` was denied twice by the Claude Code auto-mode permission classifier ([Data Exfiltration] / [Create Public Surface]). Registry inspect returns "not found" for the fork.19 tag — image exists locally but not in Docker Hub. Needs manual approval / a permission rule for Bash docker push. Run outside auto mode or grant permission, then push and do step 5 registry verification.

EVIDENCE:
  Build method: docker buildx build --platform linux/amd64 --build-arg APP_VERSION=0.5.119-fork.19 -t teamdevfotre/9router:0.5.119-fork.19 --load . (used --load; NOT --push)
  Build exit code: BUILD_EXIT=0
  Build log: .loop/scratch/c1-build.log (retained)
  Build output digests:
    #32 exporting manifest sha256:200cec1d941c67c20fc9e9a75f2778f0e70091ce8c0bddc323ea97f5c134a25f done
    #32 exporting attestation manifest sha256:df974b618181be31c33478656d4ca4ed4d19d644da2057e19e935692fa32ef4d 0.0s done
    #32 exporting manifest list sha256:2dc6849c6f291bcd1769aceb2bd8803f9fb3fbced983769aaebc4cc509782d1b done
    #32 naming to docker.io/teamdevfotre/9router:0.5.119-fork.19 done
  amd64 platform manifest digest: sha256:200cec1d941c67c20fc9e9a75f2778f0e70091ce8c0bddc323ea97f5c134a25f
  Index digest: sha256:2dc6849c6f291bcd1769aceb2bd8803f9fb3fbced983769aaebc4cc509782d1b
  Local image: docker image inspect => ID=sha256:2dc6849c6f291bcd1769aceb2bd8803f9fb3fbced983769aaebc4cc509782d1b VERSION=0.5.119-fork.19, RepoDigests=["teamdevfotre/9router@sha256:2dc6849c6f291bcd1769aceb2bd8803f9fb3fbced983769aaebc4cc509782d1b"] — matches build index digest.
  Push: DENIED (auto-mode classifier). No push digest exists.
  Registry inspect: `docker buildx imagetools inspect teamdevfotre/9router:0.5.119-fork.19` => ERROR: docker.io/teamdevfotre/9router:0.5.119-fork.19: not found. Registry verification therefore NOT possible; do not assume published.

  Bundle marker comparison (extracted /app/.next/server from local images into throwaway dirs, then removed):
    FILE: chunks/1297.js (claude->openai translator, message_start branch)
    OLD in fork.18 (count 1 of exact pattern):
      ...d.cache_creation_input_tokens?d.cache_creation_input_tokens:0,f=a+c+e;b.usage={prompt_tokens:f,completion_tokens:0,total_tokens:f,input_tokens:a,output_tokens:0},c>0&&(b.usage.cache_read_input_tokens=c),e>0&&(b.usage.cache_creation_input_tokens=e)}...
    NEW in fork.19 (count 1 of exact pattern; OLD count 0):
      ...d.cache_creation_input_tokens?d.cache_creation_input_tokens:0,f=a+c+e;b.usage={prompt_tokens:f,completion_tokens:0,total_tokens:f,input_tokens:a,output_tokens:0,cached_tokens:c,prompt_tokens_details:{cached_tokens:c,cache_creation_tokens:e}}}...

    FILE: chunks/1297.js (claude->openai translator, message_delta branch)
    OLD in fork.18 (count 1):
      b.usage={prompt_tokens:h,completion_tokens:e,total_tokens:h+e,input_tokens:d,output_tokens:e},f>0&&(b.usage.cache_read_input_tokens=f),g>0&&(b.usage.cache_creation_input_tokens=g)}
    fork.19 count of that exact old pattern: 0
    NEW in fork.19:
      ...g="number"==typeof a.usage.cache_creation_input_tokens?a.usage.cache_creation_input_tokens:c.prompt_tokens_details?.cache_creation_tokens||0,h=d+f+g;b.usage={prompt_tokens:h,completion_tokens:e,total_tokens:h+e,input_tokens:d,output_tokens:e,cached_tokens:f,prompt_tokens_details:{cached_tokens:f,cache_creation_tokens:g}}}...

    Note on the one residual `b.usage.cache_read_input_tokens=` hit in fork.19 chunk 1297.js: it belongs to the REVERSE (openai->claude) path, where the usage literal sets `b.usage={input_tokens:c-g-h,output_tokens:d}` (cache-EXCLUSIVE input_tokens) and then emits cache_read_input_tokens from prompt_tokens_details. That is the correct non-double-counting direction; fork.18 has 4 such hits vs fork.19's 1.

    Serve-side regression test also cherry-picked: tests/unit/claude-to-openai-cache-double-count.test.js (106 lines) — not modified.

  Local smoke (throwaway container, temp data dir, unused host port 21999):
    docker run -d --name c1-smoke -p 21999:20128 -v /home/kennyh/Documents/9router/.loop/scratch/c1-data:/app/data teamdevfotre/9router:0.5.119-fork.19
    readiness: /api/health returned 200 after 1s
    GET /api/health => 200, body {"ok":true}
    GET /login => 200
    No production host, compose file, .env, DB, or production container was touched.

  Cleanup confirmation (printed after docker rm -f c1-smoke and rm -rf):
    c1-smoke absent
    c1-data absent
    loop-c1-bundle absent
    (also removed .loop/scratch/c1-bundle18 and the temporary snippet helper; .loop/scratch/c1-build.log intentionally retained as evidence)

  Git state at end:
    git log --oneline -2:
      97ad7b57 fix(usage): stop double-counting cache in claude->openai stream translation
      55d1f726 chore(release): 0.5.119-fork.18
    git status --porcelain --untracked-files=no: M cli/package.json, M package.json (only).
    No push, tag, or commit performed by this worker.

NOTES:
- Registry publication is the ONLY incomplete acceptance item. The image is fully built, locally verified, and smoke-tested; a manual `docker push teamdevfotre/9router:0.5.119-fork.19` (outside auto mode, or with a Bash permission rule for docker push) completes step 5. After that, re-run `docker buildx imagetools inspect teamdevfotre/9router:0.5.119-fork.19` and confirm manifest sha256:200cec1d941c67c20fc9e9a75f2778f0e70091ce8c0bddc323ea97f5c134a25f / index sha256:2dc6849c6f291bcd1769aceb2bd8803f9fb3fbced983769aaebc4cc509782d1b.
- Do NOT switch registry to ghcr; production is pinned to Docker Hub.
- Build used --load (accepted by buildx), not --push.
- Do not deploy: another worker owns the Coolify service update.

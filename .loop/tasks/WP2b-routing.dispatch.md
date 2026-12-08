# WP2b — Routing Lanjutan LANJUTAN (virtualModel sudah ada, sisanya belum)

Repo: /home/kennyh/Documents/9router (branch master, JANGAN commit, JANGAN push)

Sesi sebelumnya (worker-routing) MATI karena provider API error. Yang SUDAH ADA dan JANGAN dihapus:
- `src/custom/routing/virtualModel.js` (194 baris, sudah ada)
Yang BELUM ADA (buat dari nol):
- `src/custom/routing/hedge.js`
- `src/custom/routing/batch.js`
- `src/custom/eval/regression.js`
- `src/custom/eval/fixtures.js`
- `src/custom/wiring/evalRunner.js`
- `tests/unit/fork-routing-advanced.test.js`

WAJIB DIBACA DULU (urutan)
1. `/home/kennyh/Documents/9router/AGENT.md` — aturan kerja fork (WAJIB)
2. `/home/kennyh/Documents/9router/CLAUDE.md` + `/home/kennyh/Documents/9router/open-sse/AGENTS.md`
3. `/home/kennyh/Documents/9router/ROADMAP.md` §4 item 18, 19, 21
4. `/home/kennyh/Documents/9router/src/custom/routing/virtualModel.js` — SUDAH ADA, baca untuk tahu konvensi export & cara pakai kv. JANGAN hapus/ubah kecuali bug fatal (catat di NOTES).
5. `/home/kennyh/Documents/9router/src/custom/routing/complexity.js`, `shadow.js`, `cascade.js` — pola modul pure/fail-open yang harus diikuti

## TUJUAN
Lengkapi 3 item ROADMAP yang belum ada:
B) **Regression eval untuk combo** (ROADMAP 18)
C) **Request hedging** (ROADMAP 19)
D) **Batch routing untuk pekerjaan non-urgent** (ROADMAP 21)

## FILE YANG KAMU MILIKI (hanya ini boleh ditulis)
- `src/custom/routing/hedge.js`
- `src/custom/routing/batch.js`
- `src/custom/eval/regression.js`
- `src/custom/eval/fixtures.js`
- `src/custom/wiring/evalRunner.js`
- `tests/unit/fork-routing-advanced.test.js`

## FILE YANG DILARANG DISENTUH
- `src/custom/routing/virtualModel.js` — wave sebelumnya, baca boleh, tulis TIDAK (kecuali bug fatal → NOTES).
- `src/custom/routing/complexity.js`, `shadow.js`, `cascade.js`, `roleAware.js` — baca boleh, tulis TIDAK.
- `src/custom/index.js` (barrel global — wave 2)
- `src/lib/db/schema.js`, `src/lib/db/migrations/**` — TIDAK BOLEH. Semua state pakai kv helper `src/lib/db/helpers/kvStore.js` (`makeKv(scope)`).
- `src/sse/handlers/chat.js`, `open-sse/handlers/chatCore.js`, `src/app/api/**`, `src/app/(dashboard)/**`
- `src/custom/notify/**`, `src/custom/cost/**`, `src/custom/security/**`, `src/custom/middleware/**`, `src/custom/observability/**`, `src/custom/catalog/**`, `src/custom/status/**`, `src/custom/billing/**` — wave lain, jangan ubah.
- `package.json` — TIDAK BOLEH menambah dependency.
- `.loop/state.md`, `LICENSE`, `.github/**`

## KONTRAK (ikuti persis)
Scope kv: `regressionFixtures`, `regressionResults`, `batchJobs`.

### B. Regression eval
- Fixture: `{ id, prompt, expected, combo?, provider?, model?, threshold? }` (`expected` = string yang harus muncul, atau `{ contains: [...] }`).
- `runRegressionEval({ fixtures, results })` → `{ total, passed, failed, failures: [{ id, reason }], passRate }`
- `results` = array `{ id, output, error?, latencyMs? }`.
- `compareToBaseline(current, baseline)` → `{ improved, regressed, same, deltas: [{ id, status }] }` (status: "improved" | "regressed" | "same").
- Fixture boleh punya `minPassRate`; kalau passRate < minPassRate → hasil ditandai gagal.
- `evalRunner.js` = satu-satunya tempat yang memanggil repo usage/combo: `loadFixtures()`, `saveResults(results)`, `listRegressionResults()`.
### C. Hedging
- `createHedgeRunner({ primary, secondary, delayMs, shouldHedge })` → `run(request)`:
  - Jalankan `primary`; kalau setelah `delayMs` primary belum selesai, jalankan `secondary`; yang pertama selesai menang, yang lain dibatalkan (AbortController).
  - `shouldHedge(ctx)` default: `ctx.estimatedTokens > 8000 || ctx.stream === true`. Boleh dioverride.
  - Return: `{ winner: "primary"|"secondary", value, hedged: boolean, latencyMs }`.
  - Primary gagal sebelum hedge aktif → error primary diteruskan (fail-open ke pemanggil).
  - Signal diteruskan ke kedua runner.
### D. Batch routing
- `enqueueBatchJob({ items, target, priority })` → `{ id, status: "queued", count }`.
- `processBatchJobs({ runner, concurrency, maxPerJob })` → menjalankan job berantrean, concurrency default 2; priority lebih tinggi jalan lebih dulu.
- Status job: queued → running → done | failed (kv `batchJobs`).
- `listBatchJobs()` → daftar ringkas.
- Item gagal TIDAK menghentikan sisa item (fail-open per item).

## ATURAN KERJA
- JavaScript ESM, camelCase, tanpa dependency baru.
- Fail-open di batas eksternal.
- Test di `tests/unit/fork-routing-advanced.test.js`:
  - importability
  - virtual model (file sudah ada, tetap test): define → update → versi naik → rollback → `resolveVirtualModel` benar; rollback ke versi tak ada → null/error terkontrol
  - regression eval: semua pass; sebagian fail (reason jelas); passRate dihitung; minPassRate respected; baseline compare menghasilkan improved/regressed/same
  - hedging: primary cepat → winner primary, hedged false; primary lambat + secondary cepat → winner secondary, hedged true; primary error sebelum hedge → error diteruskan; abort signal benar
  - batch: 3 item, 1 gagal → 2 sukses, 1 gagal tercatat, job status done
  - Test TIDAK bergantung DB nyata untuk bagian pure; bagian kv boleh stub.

## VERIFIKASI WAJIB (output nyata, laporkan)
```
cd /home/kennyh/Documents/9router && PATH=/home/kennyh/.local/bin:$PATH npx eslint src/custom/routing/virtualModel.js src/custom/routing/hedge.js src/custom/routing/batch.js src/custom/eval src/custom/wiring/evalRunner.js tests/unit/fork-routing-advanced.test.js
cd /home/kennyh/Documents/9router/tests && PATH=/home/kennyh/.local/bin:$PATH npx vitest run unit/fork-routing-advanced.test.js
```
CATATAN: `node` default v18 → vitest TIDAK start (`styleText` tidak ada). WAJIB `PATH=/home/kennyh/.local/bin:$PATH` (node v26.8.2). Jalankan dari folder `tests/`.

Jangan jalankan `npm run build` dan jangan jalankan full suite. Kalau provider API error: ulangi, jangan abandon.

## ARTEFAK WAJIB
`/home/kennyh/Documents/9router/.loop/tasks/WP2.result.md`
```
STATUS: done | blocked
SKILLS LOADED: <nama skill, atau "none">
FILES CHANGED:
- <path> (+<baris>)
SUMMARY: <3-6 baris>
EVIDENCE:
- eslint: <output nyata>
- vitest scoped: <pass/fail nyata>
NOTES:
- File yang sudah ada sebelum sesi ini: src/custom/routing/virtualModel.js
- Virtual model: DONE / SKIP+alasan
- Regression eval: DONE / SKIP+alasan
- Hedging: DONE / SKIP+alasan
- Batch routing: DONE / SKIP+alasan
```
Jangan commit. Akhiri turn setelah artefak ditulis.

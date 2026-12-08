# WP2 — Routing Lanjutan + Eksperimen

Repo: /home/kennyh/Documents/9router (branch master, JANGAN commit, JANGAN push)

## WAJIB DIBACA DULU (urutan)
1. `/home/kennyh/Documents/9router/AGENT.md` — aturan kerja fork (WAJIB)
2. `/home/kennyh/Documents/9router/CLAUDE.md` + `/home/kennyh/Documents/9router/open-sse/AGENTS.md`
3. `/home/kennyh/Documents/9router/ROADMAP.md` §4 item 16, 18, 19, 21
4. `/home/kennyh/Documents/9router/src/custom/routing/complexity.js`, `/home/kennyh/Documents/9router/src/custom/routing/shadow.js`, `/home/kennyh/Documents/9router/src/custom/routing/cascade.js` — pola yang harus diikuti (gaya, fail-open, config block)

## TUJUAN
Implementasi 4 item ROADMAP yang belum ada, sebagai modul pure/fail-open di `src/custom/`:

A) **Virtual model / alias dengan versioning dan rollback** (ROADMAP 16)
B) **Regression eval untuk combo** (ROADMAP 18)
C) **Request hedging** (ROADMAP 19)
D) **Batch routing untuk pekerjaan non-urgent** (ROADMAP 21)

## FILE YANG KAMU MILIKI (hanya ini boleh ditulis)
- `src/custom/routing/virtualModel.js`  (registry virtual model + versioning + rollback)
- `src/custom/routing/hedge.js`        (request hedging)
- `src/custom/routing/batch.js`        (batch routing)
- `src/custom/eval/regression.js`      (regression eval untuk combo)
- `src/custom/eval/fixtures.js`        (fixture loader dari kv scope `regressionFixtures`)
- `src/custom/wiring/evalRunner.js`    (bridge: jalankan fixture terhadap combo dan bandingkan hasil)
- `tests/unit/fork-routing-advanced.test.js`

## FILE YANG DILARANG DISENTUH
- `src/custom/index.js` (barrel global — milik wave 2)
- `src/lib/db/schema.js`, `src/lib/db/migrations/**` — TIDAK BOLEH. Semua state pakai kv helper `src/lib/db/helpers/kvStore.js` (`makeKv(scope)`).
- `src/sse/handlers/chat.js`, `open-sse/handlers/chatCore.js`, `src/app/api/**`, `src/app/(dashboard)/**`
- `src/custom/routing/complexity.js`, `src/custom/routing/shadow.js`, `src/custom/routing/cascade.js` (baca boleh, tulis TIDAK)
- `package.json` — TIDAK BOLEH menambah dependency.
- `.loop/state.md`, `LICENSE`, `.github/**`

## KONTRAK YANG SUDAH DIPUTUSKAN (ikuti persis)
- Scope kv: `virtualModels` (definisi + versi), `regressionFixtures` (fixture), `regressionResults` (hasil eval), `batchJobs` (antrean batch).
- **Virtual model**:
  - `defineVirtualModel({ name, target, description })` → `{ name, target, version }`; naikkan `version` setiap `updateVirtualModel`.
  - `updateVirtualModel(name, { target, description })` → versi baru, simpan history.
  - `getVirtualModel(name)` → definisi terbaru, atau `null`.
  - `rollbackVirtualModel(name, toVersion)` → kembalikan ke versi tertentu; `toVersion` undefined = versi sebelumnya.
  - `listVirtualModelVersions(name)` → array versi urut naik.
  - Target boleh `"provider/model"` atau alias yang sudah ada (lihat `src/lib/db/repos/aliasRepo.js` untuk resolve alias).
  - Resolusi akhir: `resolveVirtualModel(name)` → `{ target, version, virtualName }` atau `null`.
- **Regression eval**:
  - Fixture bentuknya: `{ id, prompt, expected, combo?, provider?, model?, threshold? }` (expected = string yang harus muncul, atau `{ contains: [...] }`).
  - `runRegressionEval({ fixtures, results })` → `{ total, passed, failed, failures: [{ id, reason }], passRate }`
  - `results` = array `{ id, output, error?, latencyMs? }` dari pemanggilan model.
  - `compareToBaseline(current, baseline)` → `{ improved, regressed, same, deltas: [{ id, status }] }` (status: "improved" | "regressed" | "same").
  - Threshold: fixture boleh punya `minPassRate`; kalau passRate < minPassRate → hasil ditandai gagal.
  - `evalRunner.js` = satu-satunya tempat yang memanggil repo usage/combo. Fungsi: `loadFixtures()`, `saveResults(results)`, `listRegressionResults()`.
- **Hedging**:
  - `createHedgeRunner({ primary, secondary, delayMs, shouldHedge })` → `run(request)` yang menjalankan `primary`; kalau setelah `delayMs` primary belum selesai, jalankan `secondary`; yang pertama selesai menang, yang lain dibatalkan (AbortController).
  - `shouldHedge(ctx)` default: `ctx.estimatedTokens > 8000 || ctx.stream === true`. Boleh dioverride.
  - Return: `{ winner: "primary"|"secondary", value, hedged: boolean, latencyMs }`.
  - Tidak boleh throw; kalau primary gagal sebelum hedge aktif → lempar error primary (fail-open ke pemanggil = pemanggil yang memutuskan).
  - Abort: pakai `AbortController`, dan pastikan signal diteruskan ke kedua runner.
- **Batch routing**:
  - `enqueueBatchJob({ items, target, priority })` → `{ id, status: "queued", count }`.
  - `processBatchJobs({ runner, concurrency, maxPerJob })` → menjalankan job berantrean dengan concurrency default 2; `priority` lebih tinggi jalan lebih dulu.
  - Status job: queued → running → done | failed, tersimpan di kv `batchJobs`.
  - `listBatchJobs()` → daftar ringkas.
  - Item gagal TIDAK menghentikan sisa item (fail-open per item).

## ATURAN KERJA
- Gaya kode repo: JavaScript ESM, camelCase, komentar header singkat, tanpa dependency baru.
- Semua modul HARUS fail-open di batas eksternal.
- Test di `tests/unit/fork-routing-advanced.test.js`:
  - importability
  - virtual model: define → update → versi naik → rollback → `resolveVirtualModel` benar; rollback ke versi yang tidak ada → `null`/error terkontrol
  - regression eval: semua pass, sebagian fail (reason jelas), passRate dihitung, minPassRate respected, baseline compare menghasilkan improved/regressed/same
  - hedging: primary cepat → winner primary, hedged false; primary lambat + secondary cepat → winner secondary, hedged true; primary error sebelum hedge → error diteruskan; abort signal benar
  - batch: 3 item, 1 gagal → 2 sukses, 1 gagal tercatat, job status done
  - Test TIDAK bergantung DB nyata untuk bagian pure; bagian kv boleh pakai DB temp/paling banyak mock kv.

## VERIFIKASI WAJIB (jalankan, ambil output nyata, laporkan)
```
cd /home/kennyh/Documents/9router && PATH=/home/kennyh/.local/bin:$PATH npx eslint src/custom/routing/virtualModel.js src/custom/routing/hedge.js src/custom/routing/batch.js src/custom/eval src/custom/wiring/evalRunner.js tests/unit/fork-routing-advanced.test.js
cd /home/kennyh/Documents/9router/tests && PATH=/home/kennyh/.local/bin:$PATH npx vitest run unit/fork-routing-advanced.test.js
```
CATATAN PENTING: `node` default di mesin ini v18 → vitest TIDAK akan start (`styleText` tidak ada). WAJIB pakai `PATH=/home/kennyh/.local/bin:$PATH` (node v26.8.2). Jalankan vitest dari folder `tests/`.

Jangan jalankan `npm run build` dan jangan jalankan full suite (wave lain sedang jalan).

## ARTEFAK WAJIB (tulis di akhir, lalu akhiri turn-mu)
File: `/home/kennyh/Documents/9router/.loop/tasks/WP2.result.md`
Format persis:
```
STATUS: done | blocked
SKILLS LOADED: <nama skill yang kamu muat, atau "none">
FILES CHANGED:
- <path> (+<jumlah baris>)
SUMMARY: <3-6 baris>
EVIDENCE:
- eslint: <output nyata>
- vitest scoped: <jumlah pass/fail dari output nyata>
NOTES:
- Virtual model: DONE / SKIP+alasan
- Regression eval: DONE / SKIP+alasan
- Hedging: DONE / SKIP+alasan
- Batch routing: DONE / SKIP+alasan
```
Jangan commit. Setelah artefak ditulis, akhiri turn (pane jadi idle).

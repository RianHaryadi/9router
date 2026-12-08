# WP4 — Middleware Reliabilitas (Failover, Queue, Context, Structured Output)

Repo: /home/kennyh/Documents/9router (branch master, JANGAN commit, JANGAN push)

## WAJIB DIBACA DULU (urutan)
1. `/home/kennyh/Documents/9router/AGENT.md` — aturan kerja fork (WAJIB)
2. `/home/kennyh/Documents/9router/CLAUDE.md` + `/home/kennyh/Documents/9router/open-sse/AGENTS.md`
3. `/home/kennyh/Documents/9router/ROADMAP.md` §4 item 10, 11, 12, 13, 14
4. `/home/kennyh/Documents/9router/src/custom/pipeline.js` — pola fail-open + `diag` yang harus diikuti
5. `/home/kennyh/Documents/9router/src/sse/services/healthBreaker.js` dan `/home/kennyh/Documents/9router/src/sse/services/auth.js` — pola cooldown/backoff yang sudah ada (JANGAN dobelkan)

## TUJUAN
Implementasi 5 item ROADMAP yang belum ada, sebagai modul pure/fail-open di `src/custom/`:

A) **Mid-stream failover** (ROADMAP 13) — sambung ke model lain kalau streaming putus
B) **Request queue dengan prioritas dan backoff** (ROADMAP 10)
C) **Context window management** (ROADMAP 11) — pindah ke window lebih besar atau ringkas history
D) **Normalisasi structured output antar provider** (ROADMAP 12)
E) **Reasoning/thinking control + thinking budget per key** (ROADMAP 14)

## FILE YANG KAMU MILIKI (hanya ini boleh ditulis)
- `src/custom/middleware/streamFailover.js`
- `src/custom/middleware/queue.js`
- `src/custom/middleware/contextWindow.js`
- `src/custom/middleware/structuredOutput.js`
- `src/custom/middleware/thinking.js`
- `src/custom/wiring/middlewareBridge.js`
- `tests/unit/fork-middleware-reliability.test.js`

## FILE YANG DILARANG DISENTUH
- `src/custom/index.js` (barrel global — milik wave 2)
- `src/lib/db/schema.js`, `src/lib/db/migrations/**`, `src/lib/db/repos/apiKeysRepo.js` — TIDAK BOLEH. Semua state pakai kv helper `src/lib/db/helpers/kvStore.js` (`makeKv(scope)`). Untuk "thinking budget per key" pakai scope kv `thinkingBudget` dengan isi `{ [keyId]: { budget, enabled } }` — BUKAN kolom DB.
- `src/sse/handlers/chat.js`, `open-sse/handlers/chatCore.js`, `src/app/api/**`, `src/app/(dashboard)/**`
- `package.json` — TIDAK BOLEH menambah dependency.
- `.loop/state.md`, `LICENSE`, `.github/**`

## KONTRAK YANG SUDAH DIPUTUSKAN (ikuti persis)
### A. Mid-stream failover
- `createStreamFailover({ candidates, isFatal, onSwitch })` → `run(request)`:
  - candidates: array `{ provider, model, execute(ctx) }` berurutan prioritas.
  - Streaming = `execute(ctx)` mengembalikan `{ stream, done }` di mana `stream` adalah async iterator chunk.
  - Kalau stream ERROR di tengah (setelah ada chunk keluar) → pakai `isFatal(err)` untuk memutuskan: fatal (konten sudah terpartial ke user, tidak aman lanjut) → lempar; non-fatal → pindah ke candidate berikutnya, lanjut emit chunk dari candidate baru, catat `onSwitch({ from, to, reason, chunksEmitted })`.
  - Kalau candidate habis → lempar error terakhir.
  - Return: `{ chunks, used: { provider, model }, switches: [...] }` (chunks = async generator).
- Fungsi murni & testable: `shouldSwitchOnError(err, { chunksEmitted })` → boolean.
- Tidak boleh swallow error silently: switch SELALU accompanied by `onSwitch`.
### B. Request queue
- `createRequestQueue({ concurrency, maxQueueSize, defaultPriority })`.
- `enqueue(task, { priority })` → Promise yang resolve dengan hasil task. Priority lebih tinggi jalan lebih dulu (higher number = lebih tinggi).
- `maxQueueSize` exceeded → reject dengan error `queue_overflow` (JANGAK diamkan).
- `stats()` → `{ running, queued, completed, failed, dropped }`.
- Backoff: `enqueue(task, { priority, backoffMs })` → kalau task gagal, jalankan ulang setelah `backoffMs` (default 0 = tanpa retry), maksimum 1 retry (default) — jangan loop tanpa batas.
- Task gagal → Promise reject dengan error asli (jangan swallow).
### C. Context window management
- `estimateContextTokens(messages)` → estimasi token (pakai `estimateBodyTokens` dari `src/custom/rtk/tokenMeter.js` — sudah ada, JANGAN tulis ulang).
- `manageContext({ messages, maxTokens, reserveOutput, strategy })` → `{ messages, action: "none"|"truncate"|"summarize"|"switch", dropped, estimatedTokens }`
  - strategy: "truncate" (buang pesan terlama), "summarize" (ganti pesan lama dengan ringkasan — pakai `summarizeFn` callback yang dikirim pemanggil; kalau tidak ada, fallback ke truncate).
  - `reserveOutput` default 1024.
  - Kalau `estimatedTokens <= maxTokens` → action "none".
- `pickLargerWindow(models, current)` → dari daftar `{ provider, model, contextLength }` pilih yang contextLength-nya lebih besar dari current; `null` kalau tidak ada.
- Tidak boleh menghapus pesan `system`.
### D. Structured output
- `normalizeStructuredOutput(raw, { format })` → `{ content, format, repaired }`.
  - LLM sering mengembalikan JSON字符串 berisi markdown fence (```json ... ```). Buang fence-nya.
  - Kadang JSON-nya terpotong (invalid). `autoCloseJson(text)` dari `src/custom/toolcall/repair.js` SUDAH ADA — pakai itu, jangan tulis ulang.
  - Kalau `format === "json"` dan hasil valid → `repaired: false`; kalau sempat perlu dibersihkan → `repaired: true`.
  - Kalau gagal total → `{ content: raw, format, repaired: false, error: "..." }` (jangan throw).
- `coerceToSchema(value, schema)` → hasil validasi ringan: cek tipe field wajib; kalau ada yang salah tipe → coba konversi angka/string; kalau tak bisa → `{ ok: false, errors: [...] }`.
### E. Thinking budget
- `resolveThinkingBudget({ keyId, provider, model, defaults })` → `{ budget, enabled, source }` (source: "key" | "default" | "none").
- Setter: `setThinkingBudget(keyId, { budget, enabled })`, `clearThinkingBudget(keyId)` — kv scope `thinkingBudget`.
- `applyThinkingBudget(body, { provider, budget, enabled })` → body's thinking field disesuaikan: untuk Claude-style body pakai `{ type: "enabled", budget_tokens: budget }` atau `{ type: "disabled" }`; untuk body tanpa field thinking, jangan tambahkan (biarkan provider default) KECUALI `enabled === false` dan body punya field thinking → set disabled.
- Budget default: 0 = tidak diatur (pakai default provider). Nilai negatif = invalid → abaikan (fail-open).

## ATURAN KERJA
- JavaScript ESM, camelCase, tanpa dependency baru.
- Semua modul fail-open; tidak boleh melempar keluar pada kasus normal.
- Test di `tests/unit/fork-middleware-reliability.test.js`:
  - importability
  - stream failover: candidate pertama sukses → 1 chunk, switches kosong; candidate pertama error mid-stream (non-fatal) → pindah ke candidate kedua, chunks gabungan, switches berisi 1 entri; semua gagal → error terlempar; error fatal setelah chunk → error terlempar (tidak pindah)
  - queue: 5 task dengan concurrency 2 → maks 2 berjalan bersamaan (ukur dengan counter), urutan prioritas benar (priority tinggi lebih dulu), overflow ditolak dengan `queue_overflow`, stats akurat
  - context: pesan pendek → action "none"; pesan panjang → action "truncate"/"summarize", pesan `system` selalu tersisa; `pickLargerWindow` benar
  - structured: fence markdown dibersihkan, JSON terpotong di-repair via autoCloseJson, JSON benar → repaired false, input rusak total → error field terisi (tidak throw); `coerceToSchema` cek tipe
  - thinking: set → resolve mengembalikan source "key"; key tanpa set → source "default"; `applyThinkingBudget` set disabled pada body Claude
  - Test TIDAK bergantung DB nyata (stub kv).

## VERIFIKASI WAJIB (jalankan, ambil output nyata, laporkan)
```
cd /home/kennyh/Documents/9router && PATH=/home/kennyh/.local/bin:$PATH npx eslint src/custom/middleware src/custom/wiring/middlewareBridge.js tests/unit/fork-middleware-reliability.test.js
cd /home/kennyh/Documents/9router/tests && PATH=/home/kennyh/.local/bin:$PATH npx vitest run unit/fork-middleware-reliability.test.js
```
CATATAN PENTING: `node` default di mesin ini v18 → vitest TIDAK akan start (`styleText` tidak ada). WAJIB pakai `PATH=/home/kennyh/.local/bin:$PATH` (node v26.8.2). Jalankan vitest dari folder `tests/`.

Jangan jalankan `npm run build` dan jangan jalankan full suite (wave lain sedang jalan).

## ARTEFAK WAJIB (tulis di akhir, lalu akhiri turn-mu)
File: `/home/kennyh/Documents/9router/.loop/tasks/WP4.result.md`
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
- Mid-stream failover: DONE / SKIP+alasan
- Request queue: DONE / SKIP+alasan
- Context window: DONE / SKIP+alasan
- Structured output: DONE / SKIP+alasan
- Thinking budget per key: DONE / SKIP+alasan
```
Jangan commit. Setelah artefak ditulis, akhiri turn (pane jadi idle).

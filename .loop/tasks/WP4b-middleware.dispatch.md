# WP4b — Middleware Reliabilitas LANJUTAN (3 file sudah ada, 3 belum)

Repo: /home/kennyh/Documents/9router (branch master, JANGAN commit, JANGAN push)

Sesi sebelumnya (worker-ops) MATI karena provider API limit. Yang SUDAH ADA dan JANGAN dihapus:
- `src/custom/middleware/queue.js` (131 baris, sudah ada)
- `src/custom/middleware/streamFailover.js` (137 baris, sudah ada)
Yang BELUM ADA (buat dari nol):
- `src/custom/middleware/contextWindow.js`
- `src/custom/middleware/structuredOutput.js`
- `src/custom/middleware/thinking.js`
- `src/custom/wiring/middlewareBridge.js`
- `tests/unit/fork-middleware-reliability.test.js`

WAJIB DIBACA DULU (urutan)
1. `/home/kennyh/Documents/9router/AGENT.md` — aturan kerja fork (WAJIB)
2. `/home/kennyh/Documents/9router/CLAUDE.md` + `/home/kennyh/Documents/9router/open-sse/AGENTS.md`
3. `/home/kennyh/Documents/9router/ROADMAP.md` §4 item 10, 11, 12, 13, 14
4. `/home/kennyh/Documents/9router/src/custom/middleware/queue.js` dan `streamFailover.js` — SUDAH ADA, baca untuk tahu konvensi yang dipakai (nama export, gaya, fail-open). JANGAN ubah kedua file itu kecuali ada bug yang benar-benar fatal — kalau ada, catat di NOTES.
5. `/home/kennyh/Documents/9router/src/custom/pipeline.js` — pola fail-open + `diag`
6. `/home/kennyh/Documents/9router/src/custom/rtk/tokenMeter.js` — `estimateBodyTokens` SUDAH ADA, pakai jangan tulis ulang
7. `/home/kennyh/Documents/9router/src/custom/toolcall/repair.js` — `autoCloseJson` SUDAH ADA, pakai jangan tulis ulang

## TUJUAN
Lengkapi 3 item ROADMAP yang belum ada:
C) **Context window management** (ROADMAP 11)
D) **Normalisasi structured output antar provider** (ROADMAP 12)
E) **Reasoning/thinking control + thinking budget per key** (ROADMAP 14)

## FILE YANG KAMU MILIKI (hanya ini boleh ditulis)
- `src/custom/middleware/contextWindow.js`
- `src/custom/middleware/structuredOutput.js`
- `src/custom/middleware/thinking.js`
- `src/custom/wiring/middlewareBridge.js`
- `tests/unit/fork-middleware-reliability.test.js`

## FILE YANG DILARANG DISENTUH
- `src/custom/middleware/queue.js`, `src/custom/middleware/streamFailover.js` — milik wave sebelumnya, baca boleh, tulis TIDAK (kecuali bug fatal → catat di NOTES).
- `src/custom/index.js` (barrel global — wave 2)
- `src/lib/db/schema.js`, `src/lib/db/migrations/**`, `src/lib/db/repos/apiKeysRepo.js` — TIDAK BOLEH. Untuk "thinking budget per key" pakai kv scope `thinkingBudget` dengan isi `{ [keyId]: { budget, enabled } }` — BUKAN kolom DB.
- `src/sse/handlers/chat.js`, `open-sse/handlers/chatCore.js`, `src/app/api/**`, `src/app/(dashboard)/**`
- `src/custom/notify/**`, `src/custom/cost/**`, `src/custom/security/**`, `src/custom/observability/**`, `src/custom/catalog/**`, `src/custom/status/**`, `src/custom/billing/**`, `src/custom/routing/**` — wave lain, jangan ubah.
- `package.json` — TIDAK BOLEH menambah dependency.
- `.loop/state.md`, `LICENSE`, `.github/**`

## KONTRAK (ikuti persis)
### C. Context window management
- `estimateContextTokens(messages)` → estimasi token (pakai `estimateBodyTokens` dari `src/custom/rtk/tokenMeter.js` — sudah ada, JANGAN tulis ulang).
- `manageContext({ messages, maxTokens, reserveOutput, strategy })` → `{ messages, action: "none"|"truncate"|"summarize"|"switch", dropped, estimatedTokens }`
  - strategy: "truncate" (buang pesan terlama), "summarize" (ganti pesan lama dengan ringkasan — pakai `summarizeFn` callback dari pemanggil; tanpa callback → fallback truncate).
  - `reserveOutput` default 1024.
  - `estimatedTokens <= maxTokens` → action "none".
- `pickLargerWindow(models, current)` → dari daftar `{ provider, model, contextLength }` pilih yang contextLength-nya lebih besar dari current; `null` kalau tidak ada.
- JANGAN pernah menghapus pesan `system`.
### D. Structured output
- `normalizeStructuredOutput(raw, { format })` → `{ content, format, repaired }`.
  - Buang markdown fence (```json ... ```).
  - JSON terpotong → pakai `autoCloseJson` dari `src/custom/toolcall/repair.js` (sudah ada).
  - format "json" valid → `repaired: false`; sempat perlu dibersihkan → `repaired: true`.
  - Gagal total → `{ content: raw, format, repaired: false, error: "..." }` (jangan throw).
- `coerceToSchema(value, schema)` → `{ ok, value, errors }`: cek tipe field wajib; coba konversi angka/string; kalau tak bisa → `ok: false` + errors.
### E. Thinking budget
- `resolveThinkingBudget({ keyId, provider, model, defaults })` → `{ budget, enabled, source }` (source: "key" | "default" | "none").
- `setThinkingBudget(keyId, { budget, enabled })`, `clearThinkingBudget(keyId)` — kv scope `thinkingBudget`.
- `applyThinkingBudget(body, { provider, budget, enabled })` → body thinking disesuaikan: Claude-style `{ type: "enabled", budget_tokens: budget }` atau `{ type: "disabled" }`; body tanpa field thinking jangan ditambah, KECUALI `enabled === false` dan body punya field thinking → set disabled.
- Budget default 0 = tidak diatur (pakai default provider). Nilai negatif = invalid → abaikan (fail-open).

## ATURAN KERJA
- JavaScript ESM, camelCase, tanpa dependency baru.
- Fail-open; tidak melempar keluar pada kasus normal.
- Test di `tests/unit/fork-middleware-reliability.test.js`:
  - importability semua modul
  - queue: 5 task concurrency 2 → maks 2 berjalan bersamaan (counter), urutan priority benar, overflow ditolak `queue_overflow`, stats akurat
  - stream failover: kandidat 1 sukses → 1 chunk, switches kosong; kandidat 1 error mid-stream (non-fatal) → pindah kandidat 2, chunks gabungan, switches 1 entri; semua gagal → error terlempar; error fatal setelah chunk → error terlempar (tak pindah)
  - context: pesan pendek → "none"; pesan panjang → truncate/summarize; pesan `system` selalu tersisa; `pickLargerWindow` benar
  - structured: fence dibersihkan, JSON terpotong di-repair, JSON benar → repaired false, input rusak → error terisi (tak throw); `coerceToSchema` cek tipe
  - thinking: set → resolve source "key"; tanpa set → source "default"; `applyThinkingBudget` set disabled pada body Claude
  - Test TIDAK bergantung DB nyata (stub kv).

## VERIFIKASI WAJIB (output nyata, laporkan)
```
cd /home/kennyh/Documents/9router && PATH=/home/kennyh/.local/bin:$PATH npx eslint src/custom/middleware src/custom/wiring/middlewareBridge.js tests/unit/fork-middleware-reliability.test.js
cd /home/kennyh/Documents/9router/tests && PATH=/home/kennyh/.local/bin:$PATH npx vitest run unit/fork-middleware-reliability.test.js
```
CATATAN: `node` default v18 → vitest TIDAK start (`styleText` tidak ada). WAJIB `PATH=/home/kennyh/.local/bin:$PATH` (node v26.8.2). Jalankan dari folder `tests/`.

Jangan jalankan `npm run build` dan jangan jalankan full suite. Kalau provider API error: ulangi, jangan abandon.

## ARTEFAK WAJIB
`/home/kennyh/Documents/9router/.loop/tasks/WP4.result.md`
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
- File yang sudah ada sebelum sesi ini: src/custom/middleware/queue.js, src/custom/middleware/streamFailover.js
- Mid-stream failover: DONE / SKIP+alasan
- Request queue: DONE / SKIP+alasan
- Context window: DONE / SKIP+alasan
- Structured output: DONE / SKIP+alasan
- Thinking budget per key: DONE / SKIP+alasan
```
Jangan commit. Akhiri turn setelah artefak ditulis.

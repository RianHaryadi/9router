# FIX-1 — 2 test gagal karena SCHEMA_VERSION 13 → 14 (stale test)

Repo: /home/kennyh/Documents/9router (JANGAN commit, JANGAN push)

## BUKTI (output nyata dari orchestrator)
```
cd /home/kennyh/Documents/9router/tests && PATH=/home/kennyh/.local/bin:$PATH npx vitest run unit/fork-schema.test.js unit/api-key-token-limit.test.js
```
FAIL:
- `unit/fork-schema.test.js` "bumps SCHEMA_VERSION to 13" → `AssertionError: expected 14 to be 13` at `tests/unit/fork-schema.test.js:24`
- `unit/api-key-token-limit.test.js` "migrates the tpm columns idempotently" → `AssertionError: expected 13 to be 14` at `tests/unit/api-key-token-limit.test.js:108`

## PENYEBAB
Wave 1 (WP3) menambahkan kolom keamanan ke `apiKeys` (`secretEncrypted`, `secretCipher`, `promptProfileId`) dan menaikkan `SCHEMA_VERSION` 13 → 14 di `src/lib/db/schema.js`. Ini perubahan schema yang disengaja dan benar (kontrak schema.js: "Bump this by +1 EVERY TIME you change the schema"). Dua test lama masih meng-hardcode angka 13.

Test LAMA yang meng-hardcode versi = test usang, bukan regresi. Yang harus diperbarui adalah ekspektasinya, BUKAN dikelemahkannya.

## TUGASMU (file yang boleh kamu ubah — HANYA ini)
- `tests/unit/fork-schema.test.js`
- `tests/unit/api-key-token-limit.test.js`

TASK:
1. Di `tests/unit/fork-schema.test.js`: ubah ekspektasi `expect(SCHEMA_VERSION).toBe(13)` → `toBe(14)`. Update juga judul test DAN komentar di dalamnya supaya menyebut v14 + kolom keamanan baru (`secretEncrypted`, `secretCipher`, `promptProfileId`). Tambahkan (atau perluas test yang sudah ada) assertion bahwa `TABLES.apiKeys.columns` memuat 3 kolom baru itu — supaya bump versi ini punya bukti, bukan cuma angka yang diganti.
2. Di `tests/unit/api-key-token-limit.test.js`: test "migrates the tpm columns idempotently" punya `expect(SCHEMA_VERSION).toBe(13)` DAN `expect(latestVersion()).toBe(SCHEMA_VERSION)`. Karena migrasi 009 BELUM terdaftar di `src/lib/db/migrations/index.js`, `latestVersion()` masih 13 sementara SCHEMA_VERSION sudah 14 → assertion itu akan gagal setelah kamu ubah angkanya.
   - Perbaiki `src/lib/db/migrations/index.js`: tambahkan `import m009 from "./009-security-controls.js";` dan masukkan ke array `MIGRATIONS` (pola persis seperti m001..m008). File `src/lib/db/migrations/009-security-controls.js` SUDAH ADA (version: 14). JANGAN ubah file 009 itu sendiri.
   - Lalu `latestVersion()` jadi 14 dan kedua assertion konsisten.

## FILE YANG DILARANG DISENTUH
- `src/lib/db/schema.js` — JANGAN ubah (SCHEMA_VERSION 14 itu benar)
- `src/lib/db/migrations/009-security-controls.js` — JANGAN ubah
- `src/lib/db/migrations/001..008` — JANGAN ubah
- Test lain, `src/custom/**`, `src/app/**` — jangan sentuh
- `.loop/state.md`, `LICENSE`, `.github/**`

## VERIFIKASI WAJIB (output nyata, laporkan)
```
cd /home/kennyh/Documents/9router && PATH=/home/kennyh/.local/bin:$PATH npx eslint tests/unit/fork-schema.test.js tests/unit/api-key-token-limit.test.js src/lib/db/migrations/index.js
cd /home/kennyh/Documents/9router/tests && PATH=/home/kennyh/.local/bin:$PATH npx vitest run unit/fork-schema.test.js unit/api-key-token-limit.test.js
```
Harapan: 2 file PASS, 0 fail.

CATATAN: `node` default v18 → vitest TIDAK start. WAJIB `PATH=/home/kennyh/.local/bin:$PATH`. Jalankan dari folder `tests/`.

## ARTEFAK WAJIB
`/home/kennyh/Documents/9router/.loop/tasks/FIX1-schema.result.md`
```
STATUS: done | blocked
FILES CHANGED:
- <path> (+<baris>)
SUMMARY: <3-6 baris>
EVIDENCE:
- eslint: <output nyata>
- vitest scoped: <pass/fail nyata>
NOTES:
- fork-schema.test.js: DONE / SKIP
- api-key-token-limit.test.js: DONE / SKIP
- migrations/index.js m009: DONE / SKIP
```
Jangan commit. Akhiri turn setelah artefak ditulis.

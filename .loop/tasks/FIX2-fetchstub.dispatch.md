# FIX-2 — Test baru menimpa globalThis.fetch tanpa restore → mencemari test lain

Repo: /home/kennyh/Documents/9router (JANGAN commit, JANGAN push)

## BUKTI (output nyata dari orchestrator)
Full suite wave 1: 5477 test / 5368 pass / 10 fail. Baseline sebelum wave 1: 6 fail. Jadi 4 fail baru; 2 di antaranya (SCHEMA_VERSION) sudah ditangani FIX-1. Dua sisanya:

```
- xai/oauth service generates dashboard auth data with CLIProxyAPI PKCE size and discovered endpoints
- xai/oauth service exchanges dashboard codes against the discovered xAI token endpoint
```
Error: `TypeError: Cannot read properties of undefined (reading 'ok')` at `src/lib/oauth/providers/xai.js:74` — artinya `fetch` yang di-stub test lain bocor ke test ini, dan stub-nya tidak punya `.ok`.

Test `unit/xai-oauth-service.test.js` LALU sendiri (5 pass) dan LALU juga bersama test lain — jadi ini污染 silang antar test file, bukan bug di kode produksi.

## PENYEBAB
File test baru wave 1 meng-assign `globalThis.fetch = vi.fn(...)` secara langsung di dalam `it(...)` dan tidak pernah memulihkannya:
- `tests/unit/fork-notify-anomaly.test.js` (baris 48, 95, 102, 115, 122, 141)
- `tests/unit/fork-observability-catalog-billing.test.js` (baris 60, 110, 120, 127, 138)

Stub terakhir yang tertinggal (yang tidak mengembalikan objek `{ ok: true, ... }`) dipakai test berikutnya → `fetch(...).ok` undefined.

## TUGASMU (file yang boleh kamu ubah — HANYA ini)
- `tests/unit/fork-notify-anomaly.test.js`
- `tests/unit/fork-observability-catalog-billing.test.js`

TASK:
1. Ganti pola assign langsung dengan `vi.stubGlobal("fetch", ...)`, DAN tambahkan `afterEach(() => { vi.unstubAllGlobals(); });` di kedua file. Import `afterEach` dari "vitest" kalau belum ada.
2. Kalau test membutuhkannya, tambahkan `vi.restoreAllMocks()` di afterEach juga.
3. Pastikan tidak ada lagi `globalThis.fetch =` di kedua file.
4. JANGAN sentuh `tests/unit/xai-oauth-service.test.js` (test itu benar).

## FILE YANG DILARANG DISENTUH
- Semua test lain — jangan sentuh
- `src/**`, `open-sse/**` — jangan sentuh
- `.loop/state.md`, `LICENSE`, `.github/**`

## VERIFIKASI WAJIB (output nyata, laporkan)
```
cd /home/kennyh/Documents/9router && PATH=/home/kennyh/.local/bin:$PATH npx eslint tests/unit/fork-notify-anomaly.test.js tests/unit/fork-observability-catalog-billing.test.js
cd /home/kennyh/Documents/9router/tests && PATH=/home/kennyh/.local/bin:$PATH npx vitest run unit/fork-notify-anomaly.test.js unit/fork-observability-catalog-billing.test.js unit/xai-oauth-service.test.js
```
Harapan: 3 file PASS, 0 fail, dan `globalThis.fetch` kembali ke kondisi semula setelah kedua file test selesai.

CATATAN: `node` default v18 → vitest TIDAK start. WAJIB `PATH=/home/kennyh/.local/bin:$PATH`. Jalankan dari folder `tests/`.

## ARTEFAK WAJIB
`/home/kennyh/Documents/9router/.loop/tasks/FIX2-fetchstub.result.md`
```
STATUS: done | blocked
FILES CHANGED:
- <path> (+<baris>)
SUMMARY: <3-6 baris>
EVIDENCE:
- eslint: <output nyata>
- vitest scoped: <pass/fail nyata>
NOTES:
- stubGlobal + unstubAllGlobals: DONE / SKIP
- Sisa `globalThis.fetch =`: <jumlah, harus 0>
```
Jangan commit. Akhiri turn setelah artefak ditulis.

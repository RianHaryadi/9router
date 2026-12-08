# WP3b — Keamanan & Kontrol Akses (ULANG — file belum pernah dibuat)

Repo: /home/kennyh/Documents/9router (branch master, JANGAN commit, JANGAN push)

Sesi sebelumnya (worker-secrets) MATI karena provider API limit. Semua file di bawah BELUM ADA — buat dari nol.

WAJIB DIBACA DULU (urutan)
1. `/home/kennyh/Documents/9router/AGENT.md` — aturan kerja fork (WAJIB)
2. `/home/kennyh/Documents/9router/CLAUDE.md`
3. `/home/kennyh/Documents/9router/ROADMAP.md` §4 item 7 (Guardrails PII + secret scanner), 27 (Enkripsi API key at rest, rotasi, audit akses), 29 (RBAC, audit log, SSO), 30 (Allowlist model dan IP per key), 32 (System prompt profile per key)
4. `/home/kennyh/Documents/9router/src/lib/db/repos/apiKeysRepo.js` — kolom apiKeys yang ada sekarang
5. `/home/kennyh/Documents/9router/src/lib/db/repos/teamMembersRepo.js` — role member yang ada sekarang
6. `/home/kennyh/Documents/9router/src/sse/services/keyAccess.js` — pola validasi akses & allowlist yang sudah ada (JANGAN diduplikasi)

## TUJUAN
Implementasi 5 item ROADMAP yang belum ada, sebagai modul pure/fail-open di `src/custom/`:

A) **Secret scanner**
B) **Enkripsi API key provider at rest + rotasi + audit akses**
C) **Audit log**
D) **Allowlist model dan IP per key**
E) **System prompt profile per key**

PENTING (B): butuh kolom baru di `apiKeys`. Kamu BOLEH menambah kolom lewat **migration file baru** `src/lib/db/migrations/009-security-controls.js` DAN update `src/lib/db/schema.js` (TABLES.apiKeys + bump SCHEMA_VERSION 13 → 14). Ini satu-satunya paket yang boleh menyentuh kedua file itu. Kolom additive aman — `syncSchemaFromTables()` di `src/lib/db/migrate.js` otomatis menambah kolom yang hilang.

## FILE YANG KAMU MILIKI (hanya ini boleh ditulis)
- `src/custom/security/secretScanner.js`
- `src/custom/security/encryption.js`
- `src/custom/security/keyRotation.js`
- `src/custom/security/auditLog.js`
- `src/custom/security/allowlist.js`
- `src/custom/security/promptProfile.js`
- `src/custom/wiring/securityBridge.js`
- `src/lib/db/migrations/009-security-controls.js` (BARU)
- `src/lib/db/schema.js` (HANYA kolom apiKeys baru + SCHEMA_VERSION bump)
- `src/lib/db/repos/apiKeysRepo.js` (HANYA kolom baru: baca/tulis; jangan ubah logika lama)
- `tests/unit/fork-security-controls.test.js`

## FILE YANG DILARANG DISENTUH
- `src/custom/index.js` (barrel global — wave 2)
- `src/lib/db/migrations/001..008` — jangan ubah file lama
- `src/sse/handlers/chat.js`, `open-sse/handlers/chatCore.js`, `src/app/api/**`, `src/app/(dashboard)/**`
- `src/custom/notify/**`, `src/custom/cost/**`, `src/custom/observability/**`, `src/custom/catalog/**`, `src/custom/status/**`, `src/custom/billing/**`, `src/custom/middleware/**` — wave lain, jangan ubah.
- `package.json` — TIDAK BOLEH menambah dependency. Krypto pakai `node:crypto`.
- `.loop/state.md`, `LICENSE`, `.github/**`

## KONTRAK (ikuti persis)
### A. Secret scanner
- `scanForSecrets(text, opts)` → `{ findings: [{ type, match, index, masked }], count }`
- `maskSecret(value)` → 4 karakter terakhir saja, sisanya `***`. `"sk-abcdef123456"` → `"***3456"`.
- Pola minimum: OpenAI (`sk-`), Anthropic (`sk-ant-`), AWS (`AKIA`), private key (`-----BEGIN`), generic assignment (`api_key=`, `token=`, `password=`), URL credentials (`https://user:pass@`).
- `redactSecrets(text)` → teks dengan temuan diganti bentuk masked.
- Opts: `{ enabled, minLength = 8 }`.
### B. Enkripsi at rest
- `encryptSecret(plaintext, key)` / `decryptSecret(ciphertext, key)` — AES-256-GCM, `node:crypto`. Format: `v1:<ivBase64>:<tagBase64>:<dataBase64>`.
- Kunci dari env `SECRET_ENCRYPTION_KEY` (hex 64 char atau string → di-hash sha256 ke 32 byte). Env tidak ada → fail-open: `encryptSecret` return null, pemanggil menyimpan plaintext seperti sebelumnya (catat di NOTES). JANGAN generate key acak tiap boot.
- `isEncryptionAvailable()` → boolean.
- Kolom apiKeys baru (pilih satu, konsisten): `secretEncrypted INTEGER DEFAULT 0` + `secretCipher TEXT`. Kolom `key` lama TETAP ada (dipakai banyak tempat).
- `apiKeysRepo`: `createApiKey`/`updateApiKey` menulis `secretCipher` + `secretEncrypted` bila enkripsi tersedia; plaintext `key` tetap ditulis (kompatibilitas).
### C. Rotasi
- `rotateApiKey(id)` → key baru format `sk-9r-<random>`, encrypt bila tersedia, simpan, catat audit, return `{ id, key }` (sekali).
- `keyRotationHistory(id)` → kv scope `keyRotation`.
### D. Audit log
- `recordAudit({ actor, action, target, detail, ip })` → append kv scope `auditLog` (maks 5000 entri, pangkas yang lama).
- `listAudit({ limit = 100, actor, action })` → terbaru dulu.
- `actor` harus validasi: actor TIDAK boleh diambil bebas dari body request. Ikuti pola validasi di `src/sse/services/keyAccess.js` (session/owner/member/apiKey id yang sudah diverifikasi).
### E. Allowlist model & IP per key
- `checkModelAllowed({ keyRecord, provider, model })` → `{ allowed, reason }`
- `checkIpAllowed({ keyRecord, ip })` → `{ allowed, reason }`
- Key tanpa allowlist → allowed (backward compatible). Restricted=1 dengan allowlist kosong → denied + reason jelas.
- IP: exact string, wildcard `10.0.*.*`, CIDR IPv4 sederhana.
### F. System prompt profile per key
- Profile `{ id, name, content, ownerId }` di kv scope `promptProfiles`.
- `listPromptProfiles()`, `savePromptProfile(profile)`, `deletePromptProfile(id)`.
- `resolvePromptProfileForKey(keyRecord)` → `{ id, content }` atau `null`.
- Kolom apiKeys baru `promptProfileId TEXT` (bisa NULL).

## ATURAN KERJA
- JavaScript ESM, camelCase, `node:crypto` saja.
- Fail-open; enkripsi gagal → fallback plaintext + flag, jangan crash.
- Test di `tests/unit/fork-security-controls.test.js`:
  - importability
  - secret scanner:|OpenAI/Anthropic/AWS/private key terdeteksi; `maskSecret` benar; `redactSecrets` tak menyisakan secret asli; teks bersih → 0 temuan
  - encryption: round-trip == plaintext; ciphertext berbeda tiap kali (IV acak); tanpa env → `isEncryptionAvailable()` false dan `encryptSecret` null
  - rotation: `rotateApiKey` key baru != lama (stub repo)
  - audit: record + list; filter actor/action; actor tak valid ditolak
  - allowlist: key tanpa allowlist allowed; restricted + model tak ada → denied; CIDR `10.1.2.0/24` vs `10.1.2.55` allowed, `10.1.3.5` denied
  - prompt profile: save → list → resolve; key tanpa profile → null
  - Test TIDAK bergantung DB nyata (stub kv/repo).

## VERIFIKASI WAJIB (output nyata, laporkan)
```
cd /home/kennyh/Documents/9router && PATH=/home/kennyh/.local/bin:$PATH npx eslint src/custom/security src/custom/wiring/securityBridge.js src/lib/db/migrations/009-security-controls.js src/lib/db/repos/apiKeysRepo.js tests/unit/fork-security-controls.test.js
cd /home/kennyh/Documents/9router/tests && PATH=/home/kennyh/.local/bin:$PATH npx vitest run unit/fork-security-controls.test.js
```
CATATAN: `node` default v18 → vitest TIDAK start. WAJIB `PATH=/home/kennyh/.local/bin:$PATH`. Jalankan dari folder `tests/`.

Jangan jalankan `npm run build` dan jangan jalankan full suite. Kalau provider API error: ulangi, jangan abandon.

## ARTEFAK WAJIB
`/home/kennyh/Documents/9router/.loop/tasks/WP3.result.md`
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
- Secret scanner: DONE / SKIP+alasan
- Enkripsi at rest: DONE / SKIP+alasan
- Rotasi key: DONE / SKIP+alasan
- Audit log: DONE / SKIP+alasan
- Allowlist model+IP: DONE / SKIP+alasan
- Prompt profile per key: DONE / SKIP+alasan
- Schema: SCHEMA_VERSION 13->14, kolom baru: <daftar>
```
Jangan commit. Akhiri turn setelah artefak ditulis.

# WP3 — Keamanan & Kontrol Akses

Repo: /home/kennyh/Documents/9router (branch master, JANGAN commit, JANGAN push)

## WAJIB DIBACA DULU (urutan)
1. `/home/kennyh/Documents/9router/AGENT.md` — aturan kerja fork (WAJIB)
2. `/home/kennyh/Documents/9router/CLAUDE.md`
3. `/home/kennyh/Documents/9router/ROADMAP.md` §4 item 7 (Guardrails PII + secret scanner), 27 (Enkripsi API key at rest, rotasi, audit akses), 29 (RBAC, audit log, SSO), 30 (Allowlist model dan IP per key), 32 (System prompt profile per key)
4. `/home/kennyh/Documents/9router/src/lib/db/repos/apiKeysRepo.js` — kolom apiKeys yang ada sekarang
5. `/home/kennyh/Documents/9router/src/lib/db/repos/teamMembersRepo.js` — role member yang ada sekarang

## TUJUAN
Implementasi 5 item ROADMAP yang belum ada, sebagai modul pure/fail-open di `src/custom/`:

A) **Secret scanner** (deteksi kebocoran secret di prompt/tool result)
B) **Enkripsi API key provider at rest + rotasi + audit akses**
C) **Audit log** (jejak akses admin: siapa, kapan, apa)
D) **Allowlist model dan IP per key**
E) **System prompt profile per key**

PENTING: (B) butuh kolom baru di `apiKeys`. kamu BOLEH menambah kolom lewat **migration file baru** `src/lib/db/migrations/009-security-controls.js` DAN update `src/lib/db/schema.js` (TABLES.apiKeys + bump SCHEMA_VERSION 13 → 14). Ini satu-satunya paket yang boleh menyentuh kedua file itu — paket lain tidak boleh. Kalau kamu merasa ini bentrok dengan wave lain, catat di NOTES dan pakai mekanisme `syncSchemaFromTables()` yang sudah ada (lihat `src/lib/db/schema.js` header + `src/lib/db/migrate.js`) sehingga kolom additive tetap aman.

## FILE YANG KAMU MILIKI (hanya ini boleh ditulis)
- `src/custom/security/secretScanner.js`
- `src/custom/security/encryption.js`
- `src/custom/security/keyRotation.js`
- `src/custom/security/auditLog.js`
- `src/custom/security/allowlist.js`
- `src/custom/security/promptProfile.js`
- `src/custom/wiring/securityBridge.js`   (satu-satunya bridge ke repo/db yang ada)
- `src/lib/db/migrations/009-security-controls.js` (BARU)
- `src/lib/db/schema.js` (HANYA kolom apiKeys baru + SCHEMA_VERSION bump)
- `src/lib/db/repos/apiKeysRepo.js` (HANYA kolom baru: baca/tulis, jangan ubah logika lama)
- `tests/unit/fork-security-controls.test.js`

## FILE YANG DILARANG DISENTUH
- `src/custom/index.js` (barrel global — milik wave 2)
- `src/lib/db/migrations/001..008` — jangan ubah file lama
- `src/sse/handlers/chat.js`, `open-sse/handlers/chatCore.js`, `src/app/api/**`, `src/app/(dashboard)/**`
- `package.json` — TIDAK BOLEH menambah dependency. Krypto pakai `node:crypto` (Bawaan Node).
- `.loop/state.md`, `LICENSE`, `.github/**`

## KONTRAK YANG SUDAH DIPUTUSKAN (ikuti persis)
### A. Secret scanner
- `scanForSecrets(text, opts)` → `{ findings: [{ type, match, index, masked }], count }`.
- `maskSecret(value)` → tampilkan hanya 4 karakter terakhir, sisanya `***`. Contoh: `"sk-abcdef123456"` → `"***3456"`.
- Pola minimum: OpenAI (`sk-`), Anthropic (`sk-ant-`), AWS key (`AKIA`), private key block (`-----BEGIN`), generic bearer/token assignment (`api_key=`, `token=`, `password=`), URL with credentials (`https://user:pass@`).
- `redactSecrets(text)` → teks dengan semua temuan diganti bentuk masked-nya.
- Opts: `{ enabled, minLength = 8 }`.
### B. Enkripsi at rest
- `encryptSecret(plaintext, key)` / `decryptSecret(ciphertext, key)` — AES-256-GCM, `node:crypto`. Format ciphertext: `v1:<ivBase64>:<tagBase64>:<dataBase64>`.
- Kunci berasal dari env `SECRET_ENCRYPTION_KEY` (hex 64 char atau string apa pun → di-hash ke 32 byte via sha256). Kalau env tidak ada → modul HARUS fail-open: `encryptSecret` mengembalikan null dan pemanggil menyimpan plaintext seperti sebelumnya (rekam di NOTES). JANGAN generate key acak tiap boot (data jadi tidak bisa dibaca).
- `isEncryptionAvailable()` → boolean.
- Kolom apiKeys baru: `secretEncrypted INTEGER DEFAULT 0`, `secretCipher TEXT` (ciphertext), `secretIv TEXT` — atau lebih sederhana: satu kolom `secretCipher TEXT` + flag. Putuskan sendiri, tapi konsisten dan TERSIMPAN di schema.
- `apiKeysRepo`: `createApiKey` dan `updateApiKey` harus menulis `secretCipher` kalau enkripsi tersedia, dan `secretPlain` tetap ada supaya daftar key masih bisa ditampilkan saat encryption off (JANGAN hapus kolom `key` lama — masih dipakai banyak tempat).
### C. Rotasi
- `rotateApiKey(id)` → menghasilkan key baru (format `sk-9r-<random>`), encrypt bila tersedia, simpan, catat audit, kembalikan `{ id, key }` (hanya sekali).
- `keyRotationHistory(id)` → dari kv scope `keyRotation`.
### D. Audit log
- `recordAudit({ actor, action, target, detail, ip })` → append ke kv scope `auditLog` (maks 5000 entri, pangkas yang lama).
- `listAudit({ limit = 100, actor, action }` → entri terbaru dulu.
- `actor` = identitas yang sudah ada di repo (owner/member/apiKey id). Tidak boleh menerima actor dari body request tanpa validasi (lihat `src/sse/services/keyAccess.js` untuk pola validasi akses).
### E. Allowlist model & IP per key
- `checkModelAllowed({ keyRecord, provider, model })` → `{ allowed, reason }`.
- `checkIpAllowed({ keyRecord, ip })` → `{ allowed, reason }`.
- Aturan: key tanpa allowlist → allowed (backward compatible). Allowlist kosong tapi `restricted=1` → ditolak dengan reason jelas.
- IP: dukung CIDR sederhana (IPv4), exact string, dan wildcard `10.0.*.*`.
### F. System prompt profile per key
- Profile = `{ id, name, content, ownerId }` disimpan di kv scope `promptProfiles`.
- `listPromptProfiles()`, `savePromptProfile(profile)`, `deletePromptProfile(id)`.
- `resolvePromptProfileForKey(keyRecord)` → `{ id, content }` atau `null` (key tanpa profile → null; pemanggil tidak boleh mengubah perilaku).
- Prompt profile per key disimpan di kolom apiKeys baru `promptProfileId TEXT` (bisa NULL).

## ATURAN KERJA
- JavaScript ESM, camelCase, node:crypto saja.
- Fail-open di semua boundary. Enkripsi gagal → fallback plaintext + flag, jangan crash.
- Test di `tests/unit/fork-security-controls.test.js`:
  - importability
  - secret scanner: menemukan OpenAI/Anthropic/AWS/private key; `maskSecret` benar; `redactSecrets` tidak menyisakan secret asli; teks bersih → 0 temuan
  - encryption: round-trip encrypt→decrypt == plaintext; ciphertext berbeda tiap kali (IV acak); `isEncryptionAvailable()` false tanpa env → `encryptSecret` null
  - rotation: `rotateApiKey` menghasilkan key baru != lama (pakai stub repo, jangan DB nyata)
  - audit: record + list; list difilter actor/action; actor dari luar tak diterima
  - allowlist: key tanpa allowlist allowed; key restricted + model tak ada → denied; CIDR `10.1.2.0/24` vs `10.1.2.55` allowed, `10.1.3.5` denied
  - prompt profile: save → list → resolve untuk key yang menunjuk id itu; key tanpa profile → null
  - Test TIDAK bergantung DB nyata (stub kv/repo).

## VERIFIKASI WAJIB (jalankan, ambil output nyata, laporkan)
```
cd /home/kennyh/Documents/9router && PATH=/home/kennyh/.local/bin:$PATH npx eslint src/custom/security src/custom/wiring/securityBridge.js src/lib/db/migrations/009-security-controls.js src/lib/db/repos/apiKeysRepo.js tests/unit/fork-security-controls.test.js
cd /home/kennyh/Documents/9router/tests && PATH=/home/kennyh/.local/bin:$PATH npx vitest run unit/fork-security-controls.test.js
```
CATATAN PENTING: `node` default di mesin ini v18 → vitest TIDAK akan start (`styleText` tidak ada). WAJIB pakai `PATH=/home/kennyh/.local/bin:$PATH` (node v26.8.2). Jalankan vitest dari folder `tests/`.

Jangan jalankan `npm run build` dan jangan jalankan full suite (wave lain sedang jalan).

## ARTEFAK WAJIB (tulis di akhir, lalu akhiri turn-mu)
File: `/home/kennyh/Documents/9router/.loop/tasks/WP3.result.md`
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
- Secret scanner: DONE / SKIP+alasan
- Enkripsi at rest: DONE / SKIP+alasan
- Rotasi key: DONE / SKIP+alasan
- Audit log: DONE / SKIP+alasan
- Allowlist model+IP: DONE / SKIP+alasan
- Prompt profile per key: DONE / SKIP+alasan
- Schema: SCHEMA_VERSION 13->14, kolom baru: <daftar>
```
Jangan commit. Setelah artefak ditulis, akhiri turn (pane jadi idle).

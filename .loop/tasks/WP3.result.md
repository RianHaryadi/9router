STATUS: done
SKILLS LOADED: none
FILES CHANGED:
- src/custom/security/secretScanner.js (+71)
- src/custom/security/encryption.js (+84)
- src/custom/security/keyRotation.js (+76)
- src/custom/security/auditLog.js (+93)
- src/custom/security/allowlist.js (+101)
- src/custom/security/promptProfile.js (+66)
- src/custom/wiring/securityBridge.js (+34)
- src/lib/db/migrations/009-security-controls.js (+25, baru)
- src/lib/db/schema.js (+7/-1: SCHEMA_VERSION 13→14 + 3 kolom apiKeys)
- src/lib/db/repos/apiKeysRepo.js (+37/-4: baca/tulis secretEncrypted, secretCipher, promptProfileId; plaintext key tetap ditulis)
- src/lib/db/migrations/index.js (+2/-1 — lalu DIKEMBALIKAN sesuai batas kepemilikan file; tidak ada perubahanfinal)
- tests/unit/fork-security-controls.test.js (+200)
SUMMARY: WP3b selesai. Enam modul security murni/fail-open dibuat di src/custom/security + bridge opt-in di src/custom/wiring. Enkripsi AES-256-GCM dengan kunci dari SECRET_ENCRYPTION_KEY (hex64/sha256), IV acak, format v1:iv:tag:data. actor audit divalidasi ketat (owner/member:<id>/key:<id>; string bebas dan sk-* ditolak). Allowlist mendukung exact, wildcard, CIDR IPv4; key tanpa allowlist allowed, restricted dengan allowlist kosong denied. Rotasi menghasilkan sk-9r-<hex>, menyimpan ciphertext bila tersedia, mencatat audit + riwayat kv scope keyRotation.
EVIDENCE:
- eslint: `PATH=/home/kennyh/.local/bin:$PATH npx eslint src/custom/security src/custom/wiring/securityBridge.js src/lib/db/migrations/009-security-controls.js src/lib/db/repos/apiKeysRepo.js tests/unit/fork-security-controls.test.js` → "ESLint: No issues found" (exit 0).
- vitest scoped: `cd tests && PATH=/home/kennyh/.local/bin:$PATH npx vitest run unit/fork-security-controls.test.js` → Test Files 1 passed (1); Tests 16 passed (16); Duration ~253ms (exit 0).
NOTES:
- Secret scanner: DONE — pola OpenAI/Anthropic/AWS/private key/generic assignment/URL credentials; maskSecret, redactSecrets, opts enabled/minLength.
- Enkripsi at rest: DONE — encryptSecret/decryptSecret AES-256-GCM; tanpa env → isEncryptionAvailable() false, encryptSecret() null, repo tetap menyimpan plaintext + flag 0.
- Rotasi key: DONE — rotateApiKey(id) dengan stub repo di test; keyRotationHistory(id) dari kv scope keyRotation; audit dicatat.
- Audit log: DONE — recordAudit/listAuditappend kv scope auditLog, batas 5000 entri, filter actor/action, actor tak valid ditolak.
- Allowlist model+IP: DONE — checkModelAllowed/checkIpAllowed; CIDR 10.1.2.0/24 vs 10.1.2.55 allowed, 10.1.3.5 denied; wildcard 10.0.*.*.
- Prompt profile per key: DONE — CRUD kv scope promptProfiles + resolvePromptProfileForKey dari kolom promptProfileId.
- Schema: SCHEMA_VERSION 13->14, kolom baru: apiKeys.secretEncrypted INTEGER DEFAULT 0, apiKeys.secretCipher TEXT, apiKeys.promptProfileId TEXT.
- File migrasi 009 dibuat sesuai izin, TETAPI sengaja tidak didaftarkan ke src/lib/db/migrations/index.js (file itu di luar daftar kepemilikan). Perubahan saya pada index.js sudah dikembalikan (git checkout). Kolom tetap otomatis ditambahkan oleh syncSchemaFromTables() dari schema.js saat boot; pendaftaran 009 bisa dilakukan wave berikutnya yang memiliki izin index.js.
- Tidak ada dependency baru, tidak ada commit, tidak ada push, tidak ada npm run build, tidak ada full suite.
- Catatan keamanan: auditLog menolak actor turunan body request; ip harus berasal dari socket server (bukan X-Forwarded-For). Encrypt/decrypt fail-open dan TIDAK pernah menghasilkan kunci acak per boot.

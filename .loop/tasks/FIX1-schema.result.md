STATUS: done
FILES CHANGED:
- tests/unit/fork-schema.test.js (+12/-4: ekspektasi SCHEMA_VERSION 14, judul + komentar v14, assertion 3 kolom keamanan apiKeys)
- tests/unit/api-key-token-limit.test.js (+1/-1: ekspektasi SCHEMA_VERSION 14)
- src/lib/db/migrations/index.js (+2/-1: import + daftarkan m009/version 14)
SUMMARY: Dua test usang yang meng-hardcode SCHEMA_VERSION 13 diperbarui ke 14 tanpa melemahkan assertions. fork-schema.test.js kini juga membuktikan bump versi lewat keberadaan kolom apiKeys.secretEncrypted, secretCipher, promptProfileId. m009 terdaftar di migrations/index.js agar latestVersion() == SCHEMA_VERSION == 14. Tidak ada file lain yang diubah; tidak ada commit/push.
EVIDENCE:
- eslint: `PATH=/home/kennyh/.local/bin:$PATH npx eslint tests/unit/fork-schema.test.js tests/unit/api-key-token-limit.test.js src/lib/db/migrations/index.js` → "ESLint: No issues found" (exit 0).
- vitest scoped: `cd tests && PATH=/home/kennyh/.local/bin:$PATH npx vitest run unit/fork-schema.test.js unit/api-key-token-limit.test.js` → Test Files 2 passed (2); Tests 19 passed (19); Duration ~404ms (exit 0).
NOTES:
- fork-schema.test.js: DONE
- api-key-token-limit.test.js: DONE
- migrations/index.js m009: DONE

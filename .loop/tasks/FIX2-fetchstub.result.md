STATUS: done
FILES CHANGED:
- tests/unit/fork-notify-anomaly.test.js (+6 baris bersih; 6 assignment → stubGlobal + afterEach)
- tests/unit/fork-observability-catalog-billing.test.js (+6 baris bersih; 5 assignment → stubGlobal + afterEach)
SUMMARY: Semua `globalThis.fetch = vi.fn(...)` diganti `vi.stubGlobal("fetch", vi.fn(...))`. Kedua file meng-import `afterEach` dan memanggil `vi.unstubAllGlobals()` + `vi.restoreAllMocks()` setelah tiap test, sehingga stub tidak bocor ke file lain. Tidak ada file produksi atau test lain yang disentuh.
EVIDENCE:
- eslint: `PATH=/home/kennyh/.local/bin:$PATH npx eslint tests/unit/fork-notify-anomaly.test.js tests/unit/fork-observability-catalog-billing.test.js` → `ESLint: No issues found` (exit 0)
- vitest scoped: `cd tests && PATH=/home/kennyh/.local/bin:$PATH npx vitest run unit/fork-notify-anomaly.test.js unit/fork-observability-catalog-billing.test.js unit/xai-oauth-service.test.js` → `Test Files 3 passed (3)`, `Tests 50 passed (50)` (exit 0)
NOTES:
- stubGlobal + unstubAllGlobals: DONE (plus restoreAllMocks di afterEach kedua file)
- Sisa `globalThis.fetch =`: 0 (notify: 0, observability: 0)

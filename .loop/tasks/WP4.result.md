STATUS: done
SKILLS LOADED: none
FILES CHANGED:
- src/custom/middleware/contextWindow.js (+126)
- src/custom/middleware/structuredOutput.js (+137)
- src/custom/middleware/thinking.js (+108)
- src/custom/wiring/middlewareBridge.js (+72)
- tests/unit/fork-middleware-reliability.test.js (+328)
SUMMARY: Menambah 3 modul middleware baru (context window, structured output, thinking budget) plus wiring bridge dan test scoped. Semua modul fail-open, tanpa dependency baru; token meter dan autoCloseJson dipakai ulang. Persistence thinking budget via kv scope `thinkingBudget` (tanpa perubahan schema DB). Queue dan streamFailover existing tidak diubah — diuji lewat bridge dan test.
EVIDENCE:
- eslint: `PATH=/home/kennyh/.local/bin:$PATH npx eslint src/custom/middleware src/custom/wiring/middlewareBridge.js tests/unit/fork-middleware-reliability.test.js` → `ESLint: No issues found` (exit 0)
- vitest scoped: `cd tests && PATH=/home/kennyh/.local/bin:$PATH npx vitest run unit/fork-middleware-reliability.test.js` → `Test Files 1 passed (1)`, `Tests 24 passed (24)` (exit 0)
NOTES:
- File yang sudah ada sebelum sesi ini: src/custom/middleware/queue.js, src/custom/middleware/streamFailover.js
- Mid-stream failover: DONE (diverifikasi via test: clean 1 chunk/no switches, non-fatal switch dengan 1 entri, semua gagal → throw, fatal setelah chunk → throw tanpa pindah)
- Request queue: DONE (diverifikasi via test: 5 task concurrency 2 peak=2, prioritas benar, overflow `queue_overflow`, stats akurat)
- Context window: DONE (estimasi via `estimateBodyTokens`, truncate/summarize, system pinned, `pickLargerWindow` smallest-larger)
- Structured output: DONE (fence dibersihkan, truncasi di-repair via `autoCloseJson`, sukses `repaired:false`, gagal → `{error}` tanpa throw, `coerceToSchema`)
- Thinking budget per key: DONE (kv scope `thinkingBudget` `{[keyId]:{budget,enabled}}`, source key/default/none, negatif diabaikan, tidak inject field thinking baru)
- Tidak ada bug fatal pada queue.js / streamFailover.js yang ditemukan; kedua file sengaja tidak disentuh.

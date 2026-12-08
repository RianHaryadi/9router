STATUS: done
SKILLS LOADED: none
FILES CHANGED:
- src/custom/routing/hedge.js (+156)
- src/custom/routing/batch.js (+160)
- src/custom/eval/regression.js (+131)
- src/custom/eval/fixtures.js (+98)
- src/custom/wiring/evalRunner.js (+85)
- tests/unit/fork-routing-advanced.test.js (+238)
SUMMARY: 3 fitur ROADMAP ditambahkan: regression eval (fixture kv, runRegressionEval, compareToBaseline, runner bridge ke repo usage/combo), request hedging (delay grace, first-wins, abort loser, fail-open primary error), dan batch routing (kv batchJobs, prioritas, concurrency=2, per-item fail-open). virtualModel.js tidak disentuh. Semua modul pure/fail-open, tanpa dependency baru.
EVIDENCE:
- eslint: `ESLint: No issues found`
- vitest scoped: `PASS (16) FAIL (0)` (unit/fork-routing-advanced.test.js, 16/16)
NOTES:
- File yang sudah ada sebelum sesi ini: src/custom/routing/virtualModel.js
- Virtual model: DONE (diverifikasi oleh test: define → update → versi naik → rollback → resolve; rollback versi tak ada → null)
- Regression eval: DONE
- Hedging: DONE
- Batch routing: DONE
- Tidak ada commit/push. Tidak ada file terlarang yang diubah.

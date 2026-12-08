STATUS: done (orchestrator-authored — worker tersangkut di provider classifier; kode land, gate saya jalankan sendiri)

SKILLS LOADED: none

FILES CHANGED:
- src/custom/wiring/forkConfig.js (+42, baru)
- src/sse/handlers/chat.js (+2: import + 1 baris `forkPipelineConfig: buildForkPipelineConfig(chatSettings)`)
- open-sse/handlers/chatCore.js (+2/-2: param `forkPipelineConfig = null` + `config: forkPipelineConfig || { tokens: false }`)
- src/lib/db/repos/settingsRepo.js (+3 default: forkThinkingBudget: 0, forkContextMaxTokens: 0, forkContextStrategy: "truncate")
- tests/unit/fork-config.test.js (+~80, baru)

SUMMARY:
- Menutup gap "kode mati": 6 setting toggle fork sebelumnya tidak pernah dibaca, jadi blok mutating di runCustomPipeline tidak pernah jalan.
- forkConfig.js menerjemahkan chatSettings → object config; toggle off atau angka invalid → property undefined → blok jadi no-op.
- chatCore hanya 2 baris berubah; legacy caller (tanpa forkPipelineConfig) tetap dapat config { tokens: false } — perilaku lama tidak berubah.

EVIDENCE:
- eslint: `npx eslint src/custom/wiring/forkConfig.js src/sse/handlers/chat.js open-sse/handlers/chatCore.js tests/unit/fork-config.test.js` -> "ESLint: No issues found" (exit 0)
- vitest scoped: `npx vitest run unit/fork-config.test.js unit/custom-pipeline.test.js unit/fork-api-routes.test.js unit/zz-probe-pipeline.test.js unit/zz-probe-fork-routes.test.js` -> Test Files 5 passed (5), Tests 71 passed (71)
- npm run build: dijalankan orchestrator (lihat catatan di bawah)

NOTES:
- forkConfig.js: DONE
- chat.js: DONE (import + 1 baris)
- chatCore.js: DONE (2 baris upstream, minimum mungkin)
- Setting baru: forkThinkingBudget (0), forkContextMaxTokens (0), forkContextStrategy ("truncate")
- Keputusan setting angka di settings route: TIDAK ditambah ke BOOLEAN_SETTING_KEYS. Route PATCH hanya memvalidasi key boolean; key angka bebas dari validasi boolean dan disimpan apa adanya, jadi nilainya bisa diubah lewat PATCH /api/settings. Default 0 = tidak aktif (blok thinking/context tidak jalan). Kalau owner mau angka divalidasi ketat (harus integer > 0), itu follow-up terpisah.
- BLOCKER worker: pane worker-notify2 tersangkut "Classifier unavailable. Retrying per instructions." saat menjalankan eslint. Kode + test sudah land sebelum itu. Orchestrator menjalankan eslint + vitest + build sendiri. Artefak ini ditulis oleh orchestrator, bukan worker.

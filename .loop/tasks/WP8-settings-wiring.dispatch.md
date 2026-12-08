# WP8 — Aktifkan setting toggle fork di jalur request (1 file upstream)

Repo: /home/kennyh/Documents/9router (branch master, JANGAN commit, JANGAN push)

## MASALAH (verified oleh orchestrator)
Wave 2 (WP6) menambahkan 6 setting toggle baru di `src/lib/db/repos/settingsRepo.js` + `src/app/api/settings/route.js`:
`forkSecretScanEnabled`, `forkThinkingBudgetEnabled`, `forkContextManagementEnabled`, `forkOtelExportEnabled`, `forkStatusPageEnabled`, `forkNotificationsEnabled` (semua default false).

TAPI belum ada yang MEMBACA setting itu. `open-sse/handlers/chatCore.js:367` masih memanggil:
```js
config: { tokens: false }, // telemetry off by default; wire on via settings
```
Jadi `config.secretScan`, `config.thinking`, `config.context` selalu `undefined` → blok mutating di `src/custom/pipeline.js` tidak pernah jalan → fitur yang di-wave 1/2 = KODE MATI.

Probe orchestrator (`tests/unit/zz-probe-pipeline.test.js`) membuktikan blok itu benar-benar mengubah body KALAU config diberikan. Yang belum ada adalah sumber config-nya.

## TUGASMU
Buat supaya setting toggle benar-benar menggerakkan pipeline, DENGAN touching sesedikit mungkin upstream.

### FILE YANG KAMU MILIKI
- `open-sse/handlers/chatCore.js` (HANYA blok `runCustomPipeline` + 1 baris import/helper — JANGAN ubah baris lain)
- `src/sse/handlers/chat.js` (HANYA untuk menyuplai config ke chatCore — baca `chatSettings` yang sudah ada di situ)
- `src/custom/wiring/forkConfig.js` (BARU — tempat membangun object config dari settings)

### YANG HARUS DIJALANKAN
1. `src/custom/wiring/forkConfig.js`:
   ```js
   export function buildForkPipelineConfig(chatSettings = {}) {
     return {
       tokens: false,
       secretScan: chatSettings.forkSecretScanEnabled === true ? { enabled: true } : undefined,
       thinking: chatSettings.forkThinkingBudgetEnabled === true ? { enabled: true, budget: Number(chatSettings.forkThinkingBudget || 0) } : undefined,
       context: chatSettings.forkContextManagementEnabled === true ? { maxTokens: Number(chatSettings.forkContextMaxTokens || 0), strategy: chatSettings.forkContextStrategy || "truncate" } : undefined,
     };
   }
   ```
   - `budget` dan `maxTokens` harus > 0; kalau 0/NaN → property-nya `undefined` (blok tidak jalan).
   - Tambah 2 setting baru di `src/lib/db/repos/settingsRepo.js` DEFAULT_SETTINGS: `forkThinkingBudget: 0` (number), `forkContextMaxTokens: 0` (number). Dan `forkContextStrategy: "truncate"` (string) kalau kamu pakai.
   - Setting angka TIDAK masuk ke `BOOLEAN_SETTING_KEYS` (cuma boolean yang masuk). Cek `src/app/api/settings/route.js` bagaimana non-boolean di-handle — kalau route hanya menerima boolean, tambahkan penanganan angka untuk key baru ini ATAU biarkan default 0 dan biarkan nilainya diatur lewat API settings yang sudah ada. Baca route dulu, baru putuskan; tulis keputusannya di NOTES.

2. `src/sse/handlers/chat.js`: di dalam blok yang sudah mengambil `chatSettings` (sekitar baris 675, `const chatSettings = await getSettings();`), tambahkan 1 baris yang menyuplai config ke `handleChatCore(...)` — misalnya `forkPipelineConfig: buildForkPipelineConfig(chatSettings),`. Jangan ubah baris lain di file ini.

3. `open-sse/handlers/chatCore.js`: di parameter destructure `handleChatCore({...})` (baris 92) tambahkan `forkPipelineConfig = null`, lalu di blok `runCustomPipeline` (baris 367) ganti `config: { tokens: false }` menjadi `config: forkPipelineConfig || { tokens: false }`. Ini 2 baris perubahan di upstream —justify di NOTES kenapa ini minimum yang mungkin.

   PENTING: kalau `forkPipelineConfig` null (jalur lama / test), pipeline tetap jalan dengan `{ tokens: false }` — perilaku saat ini tidak berubah.

### VERIFIKASI WAJIB
```
cd /home/kennyh/Documents/9router && PATH=/home/kennyh/.local/bin:$PATH npx eslint src/custom/wiring/forkConfig.js src/sse/handlers/chat.js open-sse/handlers/chatCore.js
cd /home/kennyh/Documents/9router/tests && PATH=/home/kennyh/.local/bin:$PATH npx vitest run unit/custom-pipeline.test.js unit/fork-api-routes.test.js unit/zz-probe-pipeline.test.js
```
TAMBAHKAN test baru `tests/unit/fork-config.test.js`:
- `buildForkPipelineConfig({})` → semua property undefined, `tokens === false`
- `buildForkPipelineConfig({ forkSecretScanEnabled: true })` → `secretScan.enabled === true`
- `forkThinkingBudgetEnabled: true, forkThinkingBudget: 4096` → `thinking.budget === 4096`
- `forkThinkingBudgetEnabled: true` tanpa budget → `thinking` undefined
- `forkContextManagementEnabled: true, forkContextMaxTokens: 8000` → `context.maxTokens === 8000`; tanpa maxTokens → `context` undefined
- fungsi tidak melempar untuk input bukan object

### BUILD
```
cd /home/kennyh/Documents/9router && PATH=/home/kennyh/.local/bin:$PATH npm run build
```
Wajib exit 0 — ini satu-satunya paket yang boleh menyentuh build (perubahan upstream).

CATATAN: `node` default v18 → vitest TIDAK start. WAJIB `PATH=/home/kennyh/.local/bin:$PATH`. Jalankan vitest dari folder `tests/`.

### FILE YANG DILARANG DISENTUH
- `src/custom/pipeline.js` — jangan ubah (sudah benar, sudah di-probe)
- `src/app/api/fork/**`, `src/app/(dashboard)/**`, `src/custom/*` selain `src/custom/wiring/forkConfig.js`
- Test lain
- `.loop/state.md`, `LICENSE`, `.github/**`

## ARTEFAK WAJIB
`/home/kennyh/Documents/9router/.loop/tasks/WP8.result.md`
```
STATUS: done | blocked
FILES CHANGED:
- <path> (+<baris>)
SUMMARY: <3-6 baris>
EVIDENCE:
- eslint: <output nyata>
- vitest scoped: <pass/fail nyata>
- npm run build: <exit code + output tail>
NOTES:
- forkConfig.js: DONE / SKIP
- chat.js: DONE / SKIP (baris yang diubah)
- chatCore.js: DONE / SKIP (baris yang diubah + justifikasi 2 baris upstream)
- Setting baru: <daftar key + default>
- Keputusan setting angka di settings route: <bagaimana>
```
Jangan commit. Akhiri turn setelah artefak ditulis.

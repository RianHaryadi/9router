# WP6 — Wiring Modul Baru ke Jalur Request + API Routes

Repo: /home/kennyh/Documents/9router (branch master, JANGAN commit, JANGAN push)

## KONTEKS
Wave 1 (WP1–WP5) sudah membuat modul-modul baru di `src/custom/`. Kamu sekarang menyambungkannya ke jalur request dan menyiapkan API route + wiring ke `src/custom/index.js`.

WAJIB DIBACA DULU:
1. `/home/kennyh/Documents/9router/AGENT.md` — aturan kerja fork (WAJIB)
2. `/home/kennyh/Documents/9router/CLAUDE.md` + `/home/kennyh/Documents/9router/open-sse/AGENTS.md`
3. `/home/kennyh/Documents/9router/src/custom/pipeline.js` — hook yang sudah ada
4. `/home/kennyh/Documents/9router/open-sse/handlers/chatCore.js` — tempat pipeline dipanggil (sekitar baris 367)
5. `/home/kennyh/Documents/9router/src/custom/index.js` — barrel global
6. Artefak wave 1: `/home/kennyh/Documents/9router/.loop/tasks/WP1.result.md` s.d. `WP5.result.md` (baca untuk tahu nama export persis yang dibuat)

## TUJUAN
1. Export semua modul baru di `src/custom/index.js` (barrel).
2. Wire modul yang punya efek runtime ke `src/custom/pipeline.js` (TANPA mengubah upstream `chatCore.js` — hook sudah ada).
3. Buat API routes baru untuk dashboard.
4. Tambahkan setting baru di `src/lib/db/repos/settingsRepo.js` (default + key toggle) dan `src/app/api/settings/route.js` (BOOLEAN_SETTING_KEYS) JIKA modul butuh toggle global.

## FILE YANG KAMU MILIKI (hanya ini boleh ditulis)
- `src/custom/index.js`
- `src/custom/pipeline.js`
- `src/app/api/fork/virtual-models/route.js` (BARU)
- `src/app/api/fork/notifications/route.js` (BARU)
- `src/app/api/fork/cost-anomalies/route.js` (BARU)
- `src/app/api/fork/regression/route.js` (BARU)
- `src/app/api/fork/batch/route.js` (BARU)
- `src/app/api/fork/audit/route.js` (BARU)
- `src/app/api/fork/status/route.js` (BARU — PUBLIK, tanpa auth dashboard, tapi WAJIB tidak membocorkan data sensitif)
- `src/app/api/fork/billing/route.js` (BARU)
- `src/app/api/fork/otel/route.js` (BARU)
- `src/lib/db/migrations/index.js` (HANYA mendaftarkan migrasi 009)
- `src/lib/db/repos/settingsRepo.js` (HANYA tambahan default + toggle baru)
- `src/app/api/settings/route.js` (HANYA tambahan ke BOOLEAN_SETTING_KEYS)
- `tests/unit/fork-api-routes.test.js`

## PEKERJAAN TAMBAHAN (WAJIB — hasil wave 1)
`src/lib/db/migrations/009-security-controls.js` SUDAH dibuat wave 1 tapi BELUM terdaftar di `src/lib/db/migrations/index.js` (sebelumnya file itu di luar batas kepemilikan). Tugasmu: daftar migrasi 009 di `src/lib/db/migrations/index.js` — import `m009 from "./009-security-controls.js"` dan tambahkan ke array `MIGRATIONS`. Ikuti pola m001..m008 persis. Jangan ubah file lain di migrations/.

## FILE YANG DILARANG DISENTUH
- `src/sse/handlers/chat.js`, `open-sse/handlers/chatCore.js` — ARSIP TIDAK BOLEH disentuh. Kalau kamu merasa butuh hook di sana, CATAT di NOTES sebagai follow-up; jangan ubah.
- `src/lib/db/schema.js`, `src/lib/db/migrations/**`, `src/lib/db/repos/apiKeysRepo.js`
- `src/app/(dashboard)/**`, `src/shared/components/Sidebar.js` — itu wave 3 (UI)
- `src/custom/notify/**`, `src/custom/cost/**`, `src/custom/routing/**`, `src/custom/security/**`, `src/custom/middleware/**`, `src/custom/observability/**`, `src/custom/catalog/**`, `src/custom/status/**`, `src/custom/billing/**`, `src/custom/eval/**`, `src/custom/wiring/**` — milik wave 1, JANGAN ubah isinya (boleh baca & import).
- `package.json`, `.loop/state.md`, `LICENSE`, `.github/**`

## ATURAN KEAMANAN API ROUTE (WAJIB)
Pola auth dashboard di repo ini: `src/app/api/auth/status/route.js` memakai `getDashboardAuthSession(cookieStore.get("auth_token")?.value)` + `dashboardRoleOf(session)`. Lihat juga route yang sudah ada seperti `src/app/api/usage/projects/route.js` dan `src/app/api/health/matrix/route.js` (health/matrix sengaja tidak pakai auth dashboard — internal probe).

Keputusanmu (tulis di NOTES):
- Route `/api/fork/status` = PUBLIK (status page publik, ROADMAP 28). Wajib: HANYA kembalikan status aggregate per service + incident publik. JANGAN kirim API key, email, spend detail per user, atau data internal apa pun. Kalau ragu, kembalikan `{ ok: true, status: "operational", services: [] }` saja.
- Route lain (`virtual-models`, `notifications`, `cost-anomalies`, `regression`, `batch`, `audit`, `billing`, `otel`) = WAJIB butuh sesi dashboard. Pattern: kalau tidak login → 401 (atau 403 untuk role terbatas). Jangan percaya `actor`/akun dari query/body tanpa validasi — actor diambil dari session.

## DETAIL PER ROUTE
Semua route: `export const dynamic = "force-dynamic";`, pola try/catch → `{ ok: false, error }` dengan status 500, `{ ok: true, ... }` dengan 200.

- `GET/POST /api/fork/virtual-models`
  - GET → `{ ok, models: [...] }` (daftar definisi + versi)
  - POST body `{ action: "define"|"update"|"rollback", name, target, description, toVersion }` → `{ ok, model }` / `{ ok:false, error }`
- `GET/POST /api/fork/notifications`
  - GET → `{ ok, channels: [...], log: [...] }` (riwayat delivery terakhir 50)
  - POST body `{ action: "add-channel"|"remove-channel"|"test", channel, id }` → `{ ok, ... }`
  - Jangan pernah balas token channel mentah di respons. Mask: type + target bagian akhir saja.
- `GET /api/fork/cost-anomalies` → `{ ok, anomalies: [...], count }`
- `GET/POST /api/fork/regression`
  - GET → `{ ok, fixtures: [...], results: [...] }`
  - POST body `{ action: "add-fixture"|"run"|"compare", fixture, baselineId }` → `{ ok, ... }`
- `GET/POST /api/fork/batch`
  - GET → `{ ok, jobs: [...] }`
  - POST body `{ action: "enqueue", items, target, priority }` → `{ ok, job }`
- `GET /api/fork/audit` → `{ ok, entries: [...], total }`, query `limit`, `actor`, `action`
- `GET /api/fork/status` → `{ ok, status, services, incidents, updatedAt }` (PUBLIK)
- `GET/POST /api/fork/billing`
  - GET → `{ ok, balance, transactions }` untuk akun session
  - POST body `{ action: "topup", amountCents }` → `{ ok, balance }`
  - Actor diambil dari session, JANGAN dari body.
- `GET/POST /api/fork/otel`
  - GET → `{ ok, config: { enabled, endpoint, sampleRate } }` (tanpa secret)
  - POST body `{ action: "configure", enabled, endpoint, sampleRate }` → `{ ok }` / `{ action: "export", spans }` → `{ ok, exported }`

## WIRING KE `src/custom/pipeline.js`
Tambahkan blok baru di `runCustomPipeline` setelah blok yang sudah ada. Aturan:
- Semua blok baru WAJIB fail-open (try/catch per blok, tidak pernah lempar keluar).
- Config-nya opsional: kalau `config.X` tidak di-set → blok di-skip (diag.skipped.push).
- Yang WAJIB di-wire (efek nyata, bukan sekadar diagnostics):
  1. **Secret scanner** (`src/custom/security/secretScanner.js`): kalau `config.secretScan?.enabled`, scan `body.messages` (dan tool results) → kalau ada temuan, `redactSecrets` pada teks tool result sebelum dikirim, dan `diag.applied.push("secret-scan:N")`. Kalau tak ada temuan → `diag.skipped.push("secret-scan:clean")`.
  2. **Thinking budget** (`src/custom/middleware/thinking.js`): kalau `config.thinking?.enabled` dan `config.thinking.budget` → `applyThinkingBudget(body, ...)`.
  3. **Context window** (`src/custom/middleware/contextWindow.js`): kalau `config.context?.maxTokens` → `manageContext({ messages, maxTokens, strategy })` dan pakai hasilnya.
  4. **Guardrails PII + secret scan** juga boleh disambung ke `src/custom/guard/injectionFirewall.js` yang sudah ada — JANGAN buat duplikat.
- Yang HANYA diagnostics (tidak mengubah body): queue stats, virtual model resolve, batch list, otel span build.
- Tulis `diag.applied` / `diag.skipped` dengan nama stabil (mis. `"secret-scan:2"`, `"thinking-budget:4096"`).

## SETTINGS BARU (kalau perlu)
Tambahkan default di `src/lib/db/repos/settingsRepo.js` DEFAULT_SETTINGS dan key-nya di `src/app/api/settings/route.js` BOOLEAN_SETTING_KEYS:
- `forkSecretScanEnabled: false` (default off — mengubah perilaku request yang sudah berjalan harus opt-in)
- `forkThinkingBudgetEnabled: false`
- `forkContextManagementEnabled: false`
- `forkOtelExportEnabled: false`
- `forkStatusPageEnabled: false`
- `forkNotificationsEnabled: false`
Semua default OFF. Tidak boleh mengubah default yang sudah ada.

## TEST WAJIB
`tests/unit/fork-api-routes.test.js`:
- Importability: semua route file bisa di-import tanpa error.
- Contract: panggil handler GET tiap route dengan `Request` dummy → respons JSON punya `ok` boolean; untuk route publik (`/api/fork/status`) `ok: true`; untuk route yang butuh auth, tanpa session → status 401/403 (JANGAN 200 dengan ok:true). Pola dari `tests/unit/observability-api-routes.test.js` — baca file itu dulu.
- Pipeline: `runCustomPipeline` dengan config secret scan → `diag.applied` berisi "secret-scan"; config kosong → `diag.skipped` grew dan tidak ada error; pipeline dengan input weird (body bukan object) → tidak throw.

## VERIFIKASI WAJIB
```
cd /home/kennyh/Documents/9router && PATH=/home/kennyh/.local/bin:$PATH npx eslint src/custom/index.js src/custom/pipeline.js src/app/api/fork src/lib/db/repos/settingsRepo.js src/app/api/settings/route.js tests/unit/fork-api-routes.test.js
cd /home/kennyh/Documents/9router/tests && PATH=/home/kennyh/.local/bin:$PATH npx vitest run unit/fork-api-routes.test.js
```
CATATAN: `node` default v18 → vitest TIDAK start. WAJIB `PATH=/home/kennyh/.local/bin:$PATH`. Jalankan dari folder `tests/`.

Jangan jalankan `npm run build` dan jangan jalankan full suite.

## ARTEFAK WAJIB
File: `/home/kennyh/Documents/9router/.loop/tasks/WP6.result.md`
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
- Barrel exports: DONE / SKIP+alasan
- Pipeline wiring: DONE / SKIP+alasan (sebutkan blok mana yang di-wire)
- API routes: DONE / SKIP+alasan (sebutkan route mana)
- Auth: <route mana publik, mana yang 401>
- Settings baru: <daftar key + default>
- Follow-up butuh hook upstream: <list, atau "none">
```
Jangan commit. Akhiri turn setelah artefak ditulis.

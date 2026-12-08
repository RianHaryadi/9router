# WP1b — Notifikasi + Deteksi Anomali Biaya (ULANG — file belum pernah dibuat)

Repo: /home/kennyh/Documents/9router (branch master, JANGAN commit, JANGAN push)

Sesi sebelumnya (worker-notify) MATI karena provider API limit sebelum menulis file apa pun. Semua file di bawah BELUM ADA — buat dari nol.

WAJIB DIBACA DULU (urutan)
1. `/home/kennyh/Documents/9router/AGENT.md` — aturan kerja fork (WAJIB)
2. `/home/kennyh/Documents/9router/CLAUDE.md` + `/home/kennyh/Documents/9router/open-sse/AGENTS.md`
3. `/home/kennyh/Documents/9router/ROADMAP.md` §4 item 23 (Notifikasi) dan item 24 (Deteksi anomali biaya)
4. `/home/kennyh/Documents/9router/src/custom/rtk/tokenMeter.js` — contoh modul pure di src/custom (gaya kode)
5. `/home/kennyh/Documents/9router/src/custom/wiring/observabilityBridge.js` — contoh wiring ke repo (dibuat wave sebelumnya)

## TUJUAN
Implementasi 2 item ROADMAP yang belum ada, sebagai modul pure/fail-open di `src/custom/`:

A) **Notifikasi multi-channel** (Telegram / WhatsApp / Slack / Discord / Webhook)
B) **Deteksi anomali biaya**

## FILE YANG KAMU MILIKI (hanya ini boleh ditulis)
- `src/custom/notify/index.js`        (barrel)
- `src/custom/notify/channels.js`     (adapter per channel)
- `src/custom/notify/dispatcher.js`   (kirim, retry/backoff, dedup cooldown, fail-open)
- `src/custom/notify/rules.js`        (kapan notify)
- `src/custom/notify/store.js`        (konfigurasi channel + riwayat, kv)
- `src/custom/cost/anomaly.js`        (deteksi anomali biaya)
- `src/custom/wiring/notifier.js`     (bridge ke data usage)
- `tests/unit/fork-notify-anomaly.test.js`

## FILE YANG DILARANG DISENTUH
- `src/custom/index.js` (barrel global — wave 2)
- `src/lib/db/schema.js`, `src/lib/db/migrations/**` — TIDAK BOLEH. Semua state pakai kv helper `src/lib/db/helpers/kvStore.js` (`makeKv(scope)`).
- `src/sse/handlers/chat.js`, `open-sse/handlers/chatCore.js`, `src/app/api/**`, `src/app/(dashboard)/**`
- `src/custom/observability/**`, `src/custom/catalog/**`, `src/custom/status/**`, `src/custom/billing/**`, `src/custom/middleware/**`, `src/custom/routing/virtualModel.js` — wave lain, jangan ubah.
- `package.json` — TIDAK BOLEH menambah dependency. Pakai `fetch` global Node saja.
- `.loop/state.md`, `LICENSE`, `.github/**`

## KONTRAK (ikuti persis, jangan diubah sendiri)
- Scope kv: `notifications` (config channel + rules), `notificationLog` (riwayat delivery), `costAnomaly` (hasil anomali).
- Config channel: `{ id, type, target, enabled, minIntervalMs, headers? }`
  - `type`: "telegram" | "slack" | "discord" | "whatsapp" | "webhook"
  - Telegram: POST `https://api.telegram.org/bot<token>/sendMessage` body `{ chat_id, text }`
  - Slack: POST webhook `{ text }`
  - Discord: POST webhook `{ content }`
  - WhatsApp: POST `https://graph.facebook.com/v18.0/<phone>/messages`, header `Authorization: Bearer <token>`, body `{ messaging_product:"whatsapp", to, text:{ body } }`
  - Generic webhook: POST `{ text, title, severity, data }`
- API shapes:
  - `dispatchNotification({ type, title, text, severity="info", data })` → `{ ok, delivered, channelIds, errors[] }`
  - `sendToChannel(channel, payload)` → `{ ok, status, error? }`
  - `runNotificationRules(ctx)` → `{ triggered: [{ rule, channelIds }] }`, ctx = `{ quota, providerHealth, cost, errorRate }`
  - `detectCostAnomalies(usageRows, opts)` → `{ anomalies: [{ scope, baseline, actual, ratio, zscore, severity }] }`
- `detectCostAnomalies` HARUS PURE: terima array baris `{ timestamp, provider, model, cost, projectName }` + `{ windowMs, zThreshold, minSamples }`, tidak menyentuh DB. Sumber baris hanya dari `src/custom/wiring/notifier.js`.
- Deteksi: z-score per (provider|model|project) memakai baseline = window sebelumnya. `minSamples` default 20. Sampel kurang → array kosong (jangan menebak).
- `dispatcher` wajib: timeout per request (default 8 detik), max 2 retry dengan backoff, cooldown per channel (`minIntervalMs` default 60 detik → suppress duplikat), SEMUA error di-catch (fail-open, tidak pernah melempar).
- `rules.js` minimal 4 rule: `quota_near_limit`, `provider_down`, `cost_spike`, `error_rate_spike`. `evaluate(rule, ctx)` → boolean; ctx yang dipakai didokumentasikan di header file.

## ATURAN KERJA
- JavaScript ESM, camelCase, komentar header singkat, tanpa dependency baru.
- Fail-open wajib di semua boundary jaringan/DB.
- Tidak ada `console.log` nilai sensitif.
- Test di `tests/unit/fork-notify-anomaly.test.js`:
  - importability semua modul
  - `detectCostAnomalies`: normal (tidak ada anomali), lonjakan 1 provider (anomali severity tinggi), sampel kurang → kosong, input kosong → kosong
  - `evaluate` 4 rule true/false
  - `sendToChannel` dengan `globalThis.fetch` stub (JANGAN network nyata): sukses, HTTP 500 → `{ ok:false }`, timeout → `{ ok:false }`, tidak melempar
  - `dispatchNotification` cooldown: 2 panggilan beruntun `minIntervalMs` besar → hanya 1 delivery
- Test TIDAK bergantung DB nyata.

## VERIFIKASI WAJIB (output nyata, laporkan)
```
cd /home/kennyh/Documents/9router && PATH=/home/kennyh/.local/bin:$PATH npx eslint src/custom/notify src/custom/cost src/custom/wiring/notifier.js tests/unit/fork-notify-anomaly.test.js
cd /home/kennyh/Documents/9router/tests && PATH=/home/kennyh/.local/bin:$PATH npx vitest run unit/fork-notify-anomaly.test.js
```
CATATAN PENTING: `node` default di mesin ini v18 → vitest TIDAK akan start (`styleText` tidak ada). WAJIB `PATH=/home/kennyh/.local/bin:$PATH` (node v26.8.2). Jalankan vitest dari folder `tests/`.

Jangan jalankan `npm run build` dan jangan jalankan full suite. Kalau provider API error / "response stopped arriving": ini retryable — ulangi command, jangan放弃.

## ARTEFAK WAJIB
`/home/kennyh/Documents/9router/.loop/tasks/WP1.result.md`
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
- Notifikasi: DONE / SKIP+alasan (per channel)
- Anomali biaya: DONE / SKIP+alasan
```
Jangan commit. Akhiri turn setelah artefak ditulis.

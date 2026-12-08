# WP1 — Notifikasi + Deteksi Anomali Biaya

Repo: /home/kennyh/Documents/9router (branch master, JANGAN commit, JANGAN push)

## WAJIB DIBACA DULU (urutan)
1. `/home/kennyh/Documents/9router/AGENT.md` — aturan kerja fork (WAJIB)
2. `/home/kennyh/Documents/9router/CLAUDE.md` + `/home/kennyh/Documents/9router/open-sse/AGENTS.md`
3. `/home/kennyh/Documents/9router/ROADMAP.md` §4 item 23 (Notifikasi) dan item 24 (Deteksi anomali biaya)
4. Skill yang WAJIB dimuat: muat skill `test-driven-development` dan `systematic-debugging` via skill_view bila tersedia di environment; kalau tidak ada, ikuti disiplin RED-GREEN yang tertulis di AGENT.md.

## TUJUAN
Implementasi 2 item ROADMAP yang belum ada, sebagai modul pure/fail-open di `src/custom/`:

A) **Notifikasi multi-channel** (Telegram / WhatsApp / Slack / Discord / Webhook email)
B) **Deteksi anomali biaya**

## FILE YANG KAMU MILIKI (hanya ini boleh ditulis)
- `src/custom/notify/index.js`        (barrel)
- `src/custom/notify/channels.js`     (adapter per channel: telegram, slack, discord, whatsapp-cloud-api, generic webhook)
- `src/custom/notify/dispatcher.js`   (kirim, retry/backoff, dedup cooldown, fail-open)
- `src/custom/notify/rules.js`        (kapan notify: kuota hampir habis, provider down, biaya melonjak, error rate naik)
- `src/custom/notify/store.js`        (konfigurasi channel + riwayat delivery, pakai kv helper)
- `src/custom/cost/anomaly.js`        (deteksi anomali biaya)
- `src/custom/wiring/notifier.js`     (bridge ke data usage yang sudah ada)
- `tests/unit/fork-notify-anomaly.test.js`

## FILE YANG DILARANG DISENTUH
- `src/custom/index.js` (barrel global — milik wave 2)
- `src/lib/db/schema.js`, `src/lib/db/migrations/**` — TIDAK BOLEH. Semua state pakai kv helper `src/lib/db/helpers/kvStore.js` (`makeKv(scope)`).
- `src/sse/handlers/chat.js`, `open-sse/handlers/chatCore.js`, `src/app/api/**`, `src/app/(dashboard)/**`
- `package.json` — TIDAK BOLEH menambah dependency. Pakai `fetch` global Node (Node 18+) saja.
- `.loop/state.md`, `LICENSE`, `.github/**`

## KONTRAK YANG SUDAH DIPUTUSKAN (ikuti persis, jangan diubah sendiri)
- Scope kv: `notifications` (config channel + rules), `notificationLog` (riwayat delivery), `costAnomaly` (hasil anomali).
- Config channel bentuknya: `{ id, type, target, enabled, minIntervalMs, headers? }`
  - `type`: "telegram" | "slack" | "discord" | "whatsapp" | "webhook"
  - `target`: chat id / webhook url / nomor WA
  - Telegram: POST `https://api.telegram.org/bot<token>/sendMessage` body `{ chat_id, text }`
  - Slack: POST webhook dengan `{ text }`
  - Discord: POST webhook dengan `{ content }`
  - WhatsApp: WhatsApp Cloud API `POST https://graph.facebook.com/v18.0/<phone>/messages` header `Authorization: Bearer <token>` body `{ messaging_product:"whatsapp", to, text:{ body } }`
  - Generic webhook: POST `{ text, title, severity, data }`
- Semua token/URL disimpan apa adanya di kv (belum ada encrypt-at-rest di WP ini — itu WP3). JANGAN log token.
- API shapes:
  - `dispatchNotification({ type, title, text, severity="info", data })` → `{ ok, delivered, channelIds, errors[] }`
  - `sendToChannel(channel, payload)` → `{ ok, status, error? }`
  - `runNotificationRules(ctx)` → `{ triggered: [{ rule, channelIds }] }` dengan ctx `{ quota, providerHealth, cost, errorRate }`
  - `detectCostAnomalies(usageRows, opts)` → `{ anomalies: [{ scope, baseline, actual, ratio, zscore, severity }] }`
- `detectCostAnomalies` HARUS pure: terima array baris usage (`{ timestamp, provider, model, cost, projectName }`) + `{ windowMs, zThreshold, minSamples }`, tidak menyentuh DB. Sumber baris datang dari `src/custom/wiring/notifier.js` (itu satu-satunya tempat yang boleh baca repo usage).
- Deteksi anomali: z-score per (provider|model|project) memakai baseline = window sebelumnya. `minSamples` default 20. Kalau sampel kurang → return array kosong (jangan menebak).
- `dispatcher` wajib: timeout per request (default 8 detik), max 2 retry dengan backoff, cooldown per channel (`minIntervalMs`, default 60 detik → suppress duplikat), SEMUA error di-catch (fail-open, tidak boleh melempar ke pemanggil).
- `rules.js` minimal 4 rule: `quota_near_limit`, `provider_down`, `cost_spike`, `error_rate_spike`. Masing-masing pure-ish: `evaluate(rule, ctx)` → boolean, dan ctx yang dipakai didokumentasikan di header file.

## ATURAN KERJA
- Gaya kode repo: JavaScript ESM, camelCase, komentar header singkat, tanpa dependency baru.
- Fail-open wajib di semua boundary jaringan/DB.
- Tidak boleh ada `console.log` untuk nilai sensitif.
- Tulis test di `tests/unit/fork-notify-anomaly.test.js`:
  - importability semua modul
  - `detectCostAnomalies`: kasus normal (tidak ada anomali), kasus lonjakan 1 provider (ada anomali severity tinggi), sampel kurang → kosong, input kosong → kosong
  - `evaluate` rules: 4 rule true/false
  - `sendToChannel` dengan fetch di-mock (pakai `globalThis.fetch` stub, JANGAN pakai network nyata): sukses, HTTP 500 → `{ ok:false }`, timeout → `{ ok:false }`, dan tidak melempar
  - `dispatchNotification` cooldown: 2 panggilan beruntun dengan `minIntervalMs` besar → hanya 1 delivery
- Test TIDAK boleh bergantung DB nyata.

## VERIFIKASI WAJIB (jalankan, ambil output nyata, laporkan)
```
cd /home/kennyh/Documents/9router && PATH=/home/kennyh/.local/bin:$PATH npx eslint src/custom/notify src/custom/cost src/custom/wiring/notifier.js tests/unit/fork-notify-anomaly.test.js
cd /home/kennyh/Documents/9router/tests && PATH=/home/kennyh/.local/bin:$PATH npx vitest run unit/fork-notify-anomaly.test.js
```
CATATAN PENTING: `node` default di mesin ini v18 → vitest TIDAK akan start (`styleText` tidak ada). WAJIB pakai `PATH=/home/kennyh/.local/bin:$PATH` (node v26.8.2) di depan tiap perintah. Jalankan vitest dari folder `tests/`.

Jangan jalankan `npm run build` dan jangan jalankan full suite (wave lain sedang jalan); cukup scoped test + eslint. Kalau butuh build, lakukan setelah diminta.

## ARTEFAK WAJIB (tulis di akhir, lalu akhiri turn-mu)
File: `/home/kennyh/Documents/9router/.loop/tasks/WP1.result.md`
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
- Notifikasi: DONE / SKIP+alasan (per channel)
- Anomali biaya: DONE / SKIP+alasan
```
Jangan tulis nilai rahasia ke artefak. Jangan commit. Setelah artefak ditulis, akhiri turn (pane jadi idle).

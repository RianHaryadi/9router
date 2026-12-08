# WP5 — Observability Export, Auto-Sync, Status Page, Billing

Repo: /home/kennyh/Documents/9router (branch master, JANGAN commit, JANGAN push)

## WAJIB DIBACA DULU (urutan)
1. `/home/kennyh/Documents/9router/AGENT.md` — aturan kerja fork (WAJIB)
2. `/home/kennyh/Documents/9router/CLAUDE.md`
3. `/home/kennyh/Documents/9router/ROADMAP.md` §4 item 25 (Export OpenTelemetry / Langfuse), 26 (Auto-sync daftar model dan harga), 28 (Status page publik), 31 (Prepaid credit dan billing)
4. `/home/kennyh/Documents/9router/src/lib/db/repos/usageRepo.js` — fungsi query usage yang tersedia (cari: `getLatencyPercentiles`, `getProviderHealthSnapshot`, dll). Jangan tulis ulang query yang sudah ada.

## TUJUAN
Implementasi 4 item ROADMAP yang belum ada, sebagai modul pure/fail-open di `src/custom/`:

A) **Export OpenTelemetry / Langfuse** (ROADMAP 25)
B) **Auto-sync daftar model dan harga** (ROADMAP 26)
C) **Status page publik** (ROADMAP 28)
D) **Prepaid credit dan billing** (ROADMAP 31)

## FILE YANG KAMU MILIKI (hanya ini boleh ditulis)
- `src/custom/observability/otelExport.js`
- `src/custom/observability/langfuseExport.js`
- `src/custom/observability/spans.js`        (normalisasi row usage → span)
- `src/custom/catalog/autoSync.js`          (auto-sync model & harga)
- `src/custom/status/page.js`               (status page publik)
- `src/custom/billing/prepaid.js`           (prepaid credit & billing)
- `src/custom/wiring/observabilityBridge.js`
- `src/custom/wiring/catalogBridge.js`
- `tests/unit/fork-observability-catalog-billing.test.js`

## FILE YANG DILARANG DISENTUH
- `src/custom/index.js` (barrel global — milik wave 2)
- `src/lib/db/schema.js`, `src/lib/db/migrations/**`, `src/lib/db/repos/**` — TIDAK BOLEH. Semua state pakai kv helper `src/lib/db/helpers/kvStore.js` (`makeKv(scope)`).
- `src/sse/handlers/chat.js`, `open-sse/handlers/chatCore.js`, `src/app/api/**`, `src/app/(dashboard)/**`
- `package.json` — TIDAK BOLEH menambah dependency. HTTP pakai `fetch` global Node.
- `.loop/state.md`, `LICENSE`, `.github/**`

## KONTRAK YANG SUDAH DIPUTUSKAN (ikuti persis)
Scope kv: `otelConfig`, `langfuseConfig`, `modelCatalog`, `pricingCatalog`, `statusPageConfig`, `statusIncidents`, `prepaidBalances`, `prepaidTransactions`.

### A. OpenTelemetry / Langfuse
- `toSpan(row)` → span OTLP:
  `{ name, traceId (32 hex), spanId (16 hex), startTime (ISO), endTime (ISO), durationMs, attributes: { "gen_ai.system": provider, "gen_ai.request.model": model, "gen_ai.usage.input_tokens": promptTokens, "gen_ai.usage.output_tokens": completionTokens, "gen_ai.usage.cost": cost, "http.status_code" } }`
  - traceId: hex acak 32 char (crypto.randomBytes(16)); spanId 16 char.
  - `durationMs` dari `latencyMs` row; kalau 0/absent → hitung dari start/end.
- `buildOtlpPayload(spans)` → `{ resourceSpans: [{ resource: { attributes: [{ key: "service.name", value: { stringValue: name } }] }, scopeSpans: [{ scope: { name: "9router" }, spans: [ ...span OTLP wire shape... ] }] }] }`
  - Wire shape span: `{ traceId, spanId, name, startTimeUnixNano, endTimeUnixNano, attributes: [{ key, value: { stringValue|intValue|doubleValue } }] }`
- `exportOtel(spans, { endpoint, headers, timeoutMs })` → POST JSON ke endpoint (default `http://localhost:4318/v1/traces`). Return `{ ok, status }`. Timeout default 8 detik. Semua error di-catch → `{ ok:false, error }`.
- `exportLangfuse(spans, { host, publicKey, secretKey, timeoutMs })` → POST batch ke `${host}/api/public/ingestion` dengan body `{ batch: [{ type: "generation-create", body: { ... } }] }`. Return `{ ok, status }`.
- Secret (secretKey) TIDAK PERNAH ditulis ke log/artefak. Header auth pakai `Basic base64(publicKey:secretKey)`.
- Config: `saveOtelConfig(cfg)`, `getOtelConfig()` → `{ enabled, endpoint, headers, sampleRate }`; `sampleRate` default 1.0.
- `shouldSample(rate, seed)` → boolean deterministik dari hash seed (bukan Math.random, supaya bisa diuji).
### B. Auto-sync model & harga
- `syncCatalog({ models, pricing, source })` → upsert ke kv `modelCatalog` & `pricingCatalog`. Bentuk entri: `{ provider, model, contextLength?, inputPrice, outputPrice, updatedAt, source }`.
- `diffCatalog(current, incoming)` → `{ added: [], changed: [], removed: [], unchanged }` (removed = ada di current tapi tidak di incoming).
- `listCatalog({ provider })` → entri terfilter.
- `applyCatalogDiff(incoming, { dryRun })` → `{ applied, skipped }`.
- Fetch harga dari sumber eksternal: JANGAN hardcode URL+token yang tidak ada. Sediakan `fetchRemoteCatalog(url, { timeoutMs, headers })` yang menerima URL dari config/env (`CATALOG_SYNC_URL`), default null → tidak ada sync. Kalau env tidak ada → `syncFromRemote()` return `{ ok:false, error: "no_source" }`.
### C. Status page publik
- `getStatusPage()` → `{ enabled, title, updatedAt, services: [{ id, name, status: "operational"|"degraded"|"outage"|"maintenance", uptime, latencyMs }] }`.
- `recordIncident({ service, severity, title, body, resolved })` → simpan ke kv `statusIncidents`.
- `listIncidents({ limit })` → terbaru dulu.
- `buildPublicStatus({ now })` → `{ status, services, incidents, updatedAt }` di mana status overall = "outage" kalau ada outage, "degraded" kalau ada degraded, selainnya "operational".
- Service status diturunkan dari data health yang sudah ada: `deriveServiceStatus(healthRows)` — input `{ provider, model, errorRate, latencyMs, state }` → status. `state === "open"` → outage; errorRate > 0.2 → degraded; selainnya operational.
### D. Prepaid credit & billing
- `getBalance(accountId)` → `{ accountId, balanceCents, currency: "IDR" }` (default 0).
- `topUp(accountId, amountCents, { reference })` → `{ ok, balanceCents }`. WAJIB: `amountCents` > 0 integer, selain itu tolak `{ ok:false, error }`.
- `charge(accountId, amountCents, { taskId })` → `{ ok, balanceCents, charged }`.
  - Saldo kurang → `{ ok:false, error: "insufficient_credit", balanceCents }` dan TIDAK mengubah saldo.
  - Idempoten: `taskId` yang sama tidak boleh charge dua kali → `{ ok:true, charged:false }`.
- `listTransactions(accountId)` → mutasi terbaru dulu.
- Catatan: repo ini sudah punya `budgetLimitCents` per API key (ANGGARAAN, bukan saldo). Prepaid credit ini SALDO yang boleh=top up; jangan ganggu logika budget yang ada.

## ATURAN KERJA
- JavaScript ESM, camelCase, `node:crypto` untuk id, `fetch` global untuk HTTP. Tanpa dependency baru.
- Fail-open di semua boundary (network/DB). Tidak ada `console.log` nilai sensitif.
- Test di `tests/unit/fork-observability-catalog-billing.test.js`:
  - importability
  - `toSpan`: row usage → span dengan traceId 32 hex, spanId 16 hex, attributes benar
  - `buildOtlpPayload`: shape resourceSpans/scopeSpans/spans benar, startTimeUnixNano numeric
  - `exportOtel` dengan `globalThis.fetch` stub: sukses 200 → ok true; 500 → ok false (tidak throw); timeout → ok false
  - `exportLangfuse`: batch body berisi type "generation-create"; header Basic ada; secretKey tidak muncul di body
  - `shouldSample`: rate 1 → selalu true; rate 0 → selalu false; rate 0.5 deterministik (panggilan sama → hasil sama)
  - `diffCatalog`: added/changed/removed/removed benar
  - `syncFromRemote` tanpa env → ok false error "no_source"
  - status page: deriveServiceStatus (open→outage, errorRate>0.2→degraded, else operational); buildPublicStatus overall benar; incident list urut
  - billing: topUp menambah saldo; charge mengurangi; saldo kurang → ok false + saldo tak berubah; charge dengan taskId sama dua kali → charged false di kedua call; amountCents 0/negatif ditolak
  - Test TIDAK bergantung DB nyata (stub kv).

## VERIFIKASI WAJIB (jalankan, ambil output nyata, laporkan)
```
cd /home/kennyh/Documents/9router && PATH=/home/kennyh/.local/bin:$PATH npx eslint src/custom/observability src/custom/catalog src/custom/status src/custom/billing/prepaid.js src/custom/wiring/observabilityBridge.js src/custom/wiring/catalogBridge.js tests/unit/fork-observability-catalog-billing.test.js
cd /home/kennyh/Documents/9router/tests && PATH=/home/kennyh/.local/bin:$PATH npx vitest run unit/fork-observability-catalog-billing.test.js
```
CATATAN PENTING: `node` default di mesin ini v18 → vitest TIDAK akan start (`styleText` tidak ada). WAJIB pakai `PATH=/home/kennyh/.local/bin:$PATH` (node v26.8.2). Jalankan vitest dari folder `tests/`.

Jangan jalankan `npm run build` dan jangan jalankan full suite (wave lain sedang jalan).

## ARTEFAK WAJIB (tulis di akhir, lalu akhiri turn-mu)
File: `/home/kennyh/Documents/9router/.loop/tasks/WP5.result.md`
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
- OTel/Langfuse export: DONE / SKIP+alasan
- Auto-sync model & harga: DONE / SKIP+alasan
- Status page: DONE / SKIP+alasan
- Prepaid credit & billing: DONE / SKIP+alasan
```
Jangan commit. Setelah artefak ditulis, akhiri turn (pane jadi idle).

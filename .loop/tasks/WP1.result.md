STATUS: done
SKILLS LOADED: none
FILES CHANGED:
- src/custom/notify/index.js (+14)
- src/custom/notify/channels.js (+84)
- src/custom/notify/dispatcher.js (+102)
- src/custom/notify/rules.js (+93)
- src/custom/notify/store.js (+108)
- src/custom/cost/anomaly.js (+113)
- src/custom/wiring/notifier.js (+90)
- tests/unit/fork-notify-anomaly.test.js (+224)
SUMMARY:
- Implemented ROADMAP §4 items 23-24 as pure/fail-open modules in src/custom/, kv scopes only (notifications / notificationLog / costAnomaly). No upstream files, schema, or dependencies touched.
- Channels: exact wire payloads for Telegram, Slack, Discord, WhatsApp (Bearer header), generic webhook. Fetch timeout via AbortController (8s default), secrets only in URL/header, never logged.
- Dispatcher: fan-out to enabled channels, 2 retries with exponential backoff, per-channel cooldown (60s default, in-memory + persisted lastSentAt), delivery log, all errors caught.
- Rules: quota_near_limit, provider_down, cost_spike, error_rate_spike; evaluate(rule, ctx) pure, ctx contract documented in header, configurable thresholds via kv.
- Anomaly: pure z-score detection per (provider|model|project), previous-window baseline, minSamples=20 guard (fewer samples -> no anomalies), no DB access inside the detector.
- Bridge: lazily imports getUsageHistory from @/lib/db/index.js as the only row source; dispatches rule/anomaly notifications; fail-open on all DB/network boundaries.
EVIDENCE:
- eslint: `cd /home/kennyh/Documents/9router && PATH=/home/kennyh/.local/bin:$PATH npx eslint src/custom/notify src/custom/cost src/custom/wiring/notifier.js tests/unit/fork-notify-anomaly.test.js` -> "ESLint: No issues found"
- vitest scoped: `cd /home/kennyh/Documents/9router/tests && PATH=/home/kennyh/.local/bin:$PATH npx vitest run unit/fork-notify-anomaly.test.js` -> RUN v4.1.12, Test Files 1 passed (1), Tests 18 passed (18), Duration 252ms
NOTES:
- Notifikasi: DONE (telegram, slack, discord, whatsapp, webhook) + retry/backoff, cooldown, dedup, fail-open.
- Anomali biaya: DONE (pure z-score, previous-window baseline, severity level, minSamples guard).
- Security: no hardcoded secrets/tokens; Telegram/WhatsApp token read from stored channel config and used only in URL/Authorization header; no sensitive values logged; all outbound fetch calls bounded by timeout; SSRF surface limited to operator-configured webhook targets (no hardcoded URLs).
- No commit, no push, no build, no full suite. Test uses stubbed kv + stubbed fetch (no real DB/network).

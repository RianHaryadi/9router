STATUS: done
SKILLS LOADED: none
FILES CHANGED:
- src/custom/index.js (+77 re-exports)
- src/custom/pipeline.js (+~90: 3 mutating blocks + 4 diagnostics blocks)
- src/app/api/fork/_auth.js (+50, shared session guard)
- src/app/api/fork/virtual-models/route.js (+44)
- src/app/api/fork/notifications/route.js (+85)
- src/app/api/fork/cost-anomalies/route.js (+34)
- src/app/api/fork/regression/route.js (+53)
- src/app/api/fork/batch/route.js (+34)
- src/app/api/fork/audit/route.js (+22)
- src/app/api/fork/status/route.js (+43)
- src/app/api/fork/billing/route.js (+39)
- src/app/api/fork/otel/route.js (+51)
- src/lib/db/migrations/index.js (+1 import, +1 array entry — m009 was already present in working tree)
- src/lib/db/repos/settingsRepo.js (+8 defaults)
- src/app/api/settings/route.js (+1 line: 6 new boolean keys)
- tests/unit/fork-api-routes.test.js (+231)
SUMMARY:
- Barrel now re-exports all wave-1 modules (notify, cost/anomaly, notifier bridge, virtual models, eval, batch, security, middleware, observability, catalog, status, billing).
- runCustomPipeline gained opt-in secret scanning (redacts tool-result text), thinking budget, context-window management; diagnostics-only blocks for queue/virtual-model/batch/otel. Each block has its own try/catch; no upstream file touched.
- Nine /api/fork routes created: virtual-models, notifications, cost-anomalies, regression, batch, audit, status(public), billing, otel. Shared _auth.js derives actor from the verified session; actor/account from body never trusted.
- Public status route uses an allow-list of fields; incident bodies (which may hold internal notes/secrets) are stripped. Notification GET masks channel tokens; OTel GET omits headers.
- Six fork settings added to DEFAULT_SETTINGS + BOOLEAN_SETTING_KEYS, all default false.
EVIDENCE:
- eslint: `cd /home/kennyh/Documents/9router && PATH=/home/kennyh/.local/bin:$PATH npx eslint src/custom/index.js src/custom/pipeline.js src/app/api/fork src/lib/db/repos/settingsRepo.js src/app/api/settings/route.js tests/unit/fork-api-routes.test.js` -> "ESLint: No issues found" (exit 0)
- vitest scoped: `cd /home/kennyh/Documents/9router/tests && PATH=/home/kennyh/.local/bin:$PATH npx vitest run unit/fork-api-routes.test.js` -> RUN v4.1.12, Test Files 1 passed (1), Tests 19 passed (19), Duration ~450ms
NOTES:
- Barrel exports: DONE
- Pipeline wiring: DONE — secret-scan, thinking-budget, context blocks mutate body; queue/virtual-model/batch/otel are diagnostics only. Guardrails PII/injection not duplicated: applyGuardrails already wired in src/sse/handlers/chat.js (read-only; not touched).
- API routes: DONE — all nine created, each force-dynamic with ok envelope; POST owner-only where config mutation/topup/export is involved.
- Auth: PUBLIC = /api/fork/status (allow-listed fields only). 401 without session = virtual-models, notifications, cost-anomalies, regression, batch, audit, billing, otel. 403 for member role on owner-only POST (define/update/rollback, channel add/remove/test, fixture/run/compare, topup, otel configure/export).
- Settings baru: forkSecretScanEnabled=false, forkThinkingBudgetEnabled=false, forkContextManagementEnabled=false, forkOtelExportEnabled=false, forkStatusPageEnabled=false, forkNotificationsEnabled=false.
- Migration 009: already present in src/lib/db/migrations/index.js in the working tree when this task started (import + array entry); verified, no further change needed beyond scope.
- Follow-up butuh hook upstream: chatCore passes `config: { tokens: false }` hardcoded (~line 367). Wiring settings-driven toggles (forkSecretScanEnabled, etc.) into that call requires editing open-sse/handlers/chatCore.js, which is forbidden here. Also chatCore calls runCustomPipeline synchronously without await — async diagnostics (queue stats, batch list) are therefore exposed via API routes instead of the pipeline.
- Security: no raw channel token, OTel header, incident body, email, spend-per-user, or session actor from body is returned by any route. No new dependency. No commit/push/build/full suite.

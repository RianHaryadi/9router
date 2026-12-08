STATUS: done
SKILLS LOADED: none
FILES CHANGED:
- src/custom/observability/spans.js (+73)
- src/custom/observability/otelExport.js (+67)
- src/custom/observability/langfuseExport.js (+115)
- src/custom/catalog/autoSync.js (+124)
- src/custom/status/page.js (+101)
- src/custom/billing/prepaid.js (+119)
- src/custom/wiring/observabilityBridge.js (+62)
- src/custom/wiring/catalogBridge.js (+46)
- tests/unit/fork-observability-catalog-billing.test.js (+330)
SUMMARY:
- Implemented 4 roadmap items as pure/fail-open modules in src/custom/ using makeKv scopes only; no upstream files, schema, or dependencies touched.
- OTel: span normalization, OTLP wire payload, collector export with 8s timeout, deterministic shouldSample, config persistence.
- Langfuse: generation-create batch ingestion with Basic auth; secretKey never enters body or logs.
- Catalog: upsert/diff/list/applyCatalogDiff + fetchRemoteCatalog/syncFromRemote driven solely by CATALOG_SYNC_URL (no hardcoded URL/token).
- Status page: deriveServiceStatus + incident store + buildPublicStatus; existing health queries reused via metricsRepo in catalogBridge.
- Billing: IDR-cents prepaid wallet with topUp/charge, insufficient-credit guard, idempotent taskId, no interaction with budgetLimitCents.
EVIDENCE:
- eslint: `ESLint: No issues found`
- vitest scoped: 27 pass, 0 fail
NOTES:
- OTel/Langfuse export: DONE
- Auto-sync model & harga: DONE
- Status page: DONE
- Prepaid credit & billing: DONE
- Security: Langfuse secretKey read from kv only for Basic header, never logged or serialized into ingestion body; no new network endpoints hardcoded; fetch timeout via AbortController.
- Idempotency marker for charge(taskId) stored in prepaidTransactions kv scope; listTransactions filters by type so markers are not surfaced.
- No commit made; no full suite/build run per instructions.

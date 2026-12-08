#!/usr/bin/env python3
"""Verify every ROADMAP §4 item is actually present in code — grep the symbol,
not the artifact claim."""
import subprocess, os, json

REPO = "/home/kennyh/Documents/9router"

ITEMS = {
  "1 Complexity routing": ["resolveComplexityModel", "classifyComplexity"],
  "2 Transform pipeline": ["runCustomPipeline", "guardedInjectCaveman", "guardedInjectPonytail", "collectCompressibleToolIndices"],
  "3 Multi-user + per-key budget": ["checkBudget", "budgetLimitCents", "teamMembers"],
  "4 Observability + replay": ["getLatencyPercentiles", "saveFallbackEvent", "replay"],
  "5 Semantic cache": ["createSemanticCache", "semanticCacheEnabled", "similarityCacheEnabled"],
  "6 Circuit breaker + health check": ["healthBreaker", "getSnapshot", "buildMatrix"],
  "7 Guardrails PII + secret scanner": ["redactChatText", "scanForSecrets", "maskSecret"],
  "8 Tool-call repair": ["repairToolArguments", "autoCloseJson"],
  "9 Cache-aware routing": ["rankByCacheWarm", "pickCacheWarmModel"],
  "10 Request queue priority+backoff": ["createRequestQueue", "queue_overflow"],
  "11 Context window mgmt": ["manageContext", "pickLargerWindow", "estimateContextTokens"],
  "12 Structured output normalize": ["normalizeStructuredOutput", "coerceToSchema"],
  "13 Mid-stream failover": ["createStreamFailover", "shouldSwitchOnError"],
  "14 Thinking control per key": ["resolveThinkingBudget", "applyThinkingBudget", "forkThinkingBudget"],
  "15 Idempotency key + dedup": ["createIdempotencyStore", "idempotencyKey"],
  "16 Virtual model alias versioning": ["defineVirtualModel", "rollbackVirtualModel", "resolveVirtualModel"],
  "17 Shadow eval A/B": ["shadowDispatch", "compareResponses", "shadowRoutingEnabled"],
  "18 Regression eval combo": ["runRegressionEval", "compareToBaseline", "loadFixtures"],
  "19 Request hedging": ["createHedgeRunner", "hedged"],
  "20 Local model tier (Ollama/vLLM)": ["ollamaModels", "ollama-local"],
  "21 Batch routing": ["enqueueBatchJob", "processBatchJobs", "batchJobs"],
  "22 Playground dashboard": ["basic-chat", "BasicChatPageClient"],
  "23 Notifications": ["dispatchNotification", "sendToChannel", "runNotificationRules"],
  "24 Cost anomaly detection": ["detectCostAnomalies", "saveAnomalies"],
  "25 OTel / Langfuse export": ["buildOtlpPayload", "exportLangfuse", "toSpan"],
  "26 Auto-sync models & pricing": ["syncCatalog", "diffCatalog", "syncFromRemote"],
  "27 Encrypt key at rest + rotation + audit": ["encryptSecret", "decryptSecret", "rotateApiKey", "recordAudit"],
  "28 Public status page": ["buildPublicStatus", "deriveServiceStatus", "recordIncident"],
  "29 RBAC + audit log + SSO": ["dashboardRoleOf", "teamMembers", "saml", "oidc"],
  "30 Model & IP allowlist per key": ["checkModelAllowed", "checkIpAllowed", "accessAllow"],
  "31 Prepaid credit & billing": ["getBalance", "topUp", "charge"],
  "32 System prompt profile per key": ["savePromptProfile", "resolvePromptProfileForKey", "promptProfileId"],
  "33 MCP gateway": ["stdioSseBridge", "api/mcp"],
}

SEARCH_DIRS = ["src", "open-sse"]
results = []
for item, symbols in ITEMS.items():
    missing = []
    for sym in symbols:
        r = subprocess.run(
            ["grep", "-rl", "--include=*.js", "--include=*.jsx", sym] + SEARCH_DIRS,
            cwd=REPO, capture_output=True, text=True)
        if not r.stdout.strip():
            missing.append(sym)
    results.append((item, missing))

ok = sum(1 for _, m in results if not m)
for item, missing in results:
    print(f"{'PASS' if not missing else 'GAP '}  {item}" + (f"  missing={missing}" if missing else ""))
print(f"\nROADMAP: {ok}/{len(results)} item terverifikasi ada di kode")

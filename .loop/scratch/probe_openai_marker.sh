#!/bin/bash
# Control probe: OpenAI-format client (sourceFormat=openai) -> claude provider.
# Compare with the Claude-format client probe (both hit minimax-code-global).
set -euo pipefail
KEY=$(awk -F= '/^HERMES_CUSTOM_9ROUTER_AIDONEXT_COM_API_KEY=/{print $2; exit}' "$HOME/.hermes/.env")
MARK="OPENAI-$(date +%s)-XYZ"
echo "marker=$MARK"
curl -s -o /dev/null https://9router.aidonext.com/v1/chat/completions \
  -H "Authorization: Bearer $KEY" -H 'Content-Type: application/json' \
  -d "{\"model\":\"mmg/MiniMax-M3.1-Flash\",\"max_tokens\":40,\"stream\":true,\"messages\":[{\"role\":\"user\",\"content\":\"$MARK say OK\"}]}"
echo "$MARK" > /tmp/marker2.txt

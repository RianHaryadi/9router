#!/bin/bash
# Probe: send a claude-format request with a unique marker, then check what
# requestDetails stored for it (content + messages).
set -euo pipefail
KEY=$(awk -F= '/^HERMES_CUSTOM_9ROUTER_AIDONEXT_COM_API_KEY=/{print $2; exit}' "$HOME/.hermes/.env")
MARK="MARKER-$(date +%s)-XYZ"
echo "marker=$MARK"
curl -s -N http://9router.aidonext.com:20128/v1/messages \
  -H "x-api-key: $KEY" -H 'anthropic-version: 2023-06-01' -H 'Content-Type: application/json' \
  -d "{\"model\":\"mmg/MiniMax-M3.1-Flash\",\"max_tokens\":60,\"stream\":true,\"messages\":[{\"role\":\"user\",\"content\":\"$MARK say OK\"}]}" \
  | grep -oE '"text":"[^"]{0,120}"' | head -3
echo "$MARK" > /tmp/marker.txt

#!/bin/bash
# Raw upstream probe: does MiniMax Code report cache_creation_input_tokens?
set -euo pipefail
KEY=$(awk -F= '/^HERMES_CUSTOM_9ROUTER_AIDONEXT_COM_API_KEY=/{print $2; exit}' "$HOME/.hermes/.env")
echo "=== /v1/messages (anthropic format) raw SSE usage frames, model mmg/MiniMax-M3.1-Flash"
curl -s -N http://9router.aidonext.com:20128/v1/messages \
  -H "x-api-key: $KEY" -H 'anthropic-version: 2023-06-01' -H 'Content-Type: application/json' \
  -d '{"model":"mmg/MiniMax-M3.1-Flash","max_tokens":20,"stream":true,"messages":[{"role":"user","content":"hi"}]}' \
  | grep -oE '"usage":\{[^}]*\}' | head -5
echo "=== grep cache_creation in whole stream"
curl -s -N http://9router.aidonext.com:20128/v1/messages \
  -H "x-api-key: $KEY" -H 'anthropic-version: 2023-06-01' -H 'Content-Type: application/json' \
  -d '{"model":"mmg/MiniMax-M3.1-Flash","max_tokens":20,"stream":true,"messages":[{"role":"user","content":"hi"}]}' \
  | grep -c cache_creation || true

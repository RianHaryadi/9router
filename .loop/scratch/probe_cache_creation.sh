#!/bin/bash
# Does the provider report cache-creation tokens at all?
# Send a FRESH (never-cached) long prefix so any cache write would show up.
set -euo pipefail
KEY=$(awk -F= '/^HERMES_CUSTOM_9ROUTER_AIDONEXT_COM_API_KEY=/{print $2; exit}' "$HOME/.hermes/.env")
FRESH="unique-$(date +%s)-$RANDOM $(python3 -c "print('tokenizer warmup context '*80)")"
for m in "mmg/MiniMax-M3.1-Flash" "cx/gpt-5.6-terra"; do
  code=$(curl -s -o /tmp/c.txt -w '%{http_code}' https://9router.aidonext.com/v1/chat/completions \
    -H "Authorization: Bearer $KEY" -H 'Content-Type: application/json' \
    -d "$(python3 - "$m" "$FRESH" <<'PY'
import json,sys
print(json.dumps({"model":sys.argv[1],"max_tokens":20,
 "messages":[{"role":"system","content":sys.argv[2]},
             {"role":"user","content":"say ok"}]}))
PY
)")
  echo "$m http=$code"
done
rm -f /tmp/c.txt

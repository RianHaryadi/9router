#!/bin/bash
set -e
KEY=$(awk -F= '/^HERMES_CUSTOM_9ROUTER_AIDONEXT_COM_API_KEY=/{print $2; exit}' /home/kennyh/.hermes/.env)
LONG="You are a senior distributed systems engineer. Reference context: $(python3 -c "print('The quick brown fox jumps over the lazy dog. ' * 60)")"
BODY=$(mktemp)
python3 - "$LONG" > "$BODY" <<'PY'
import json,sys
print(json.dumps({"model":"mmg/MiniMax-M3.1-Flash","stream":True,"max_tokens":60,
 "messages":[{"role":"system","content":sys.argv[1]},
             {"role":"user","content":"Sebut 3 hal tentang Redis Streams consumer group."}]}))
PY
for i in 1 2; do
  code=$(curl -s -N -o /tmp/lp_out.txt -w '%{http_code}' https://9router.aidonext.com/v1/chat/completions \
    -H "Authorization: Bearer $KEY" -H 'Content-Type: application/json' --data-binary @"$BODY")
  echo "turn $i http=$code bytes=$(wc -c </tmp/lp_out.txt)"
  rm -f /tmp/lp_out.txt
done
rm -f "$BODY"

#!/bin/bash
# Negative test for the per-key monthly budget gate.
# Admin ops (limit set/reset) run on the VPS; the LLM request runs locally
# with the real key so the secret never touches the VPS disk.
set -euo pipefail
C=9router-dwdbsvhv321uo2u42bzbnpsn
KID=bc46ceb9-4b22-43dc-aa9c-232e58b4a45a
KEY=$(awk -F= '/^HERMES_CUSTOM_9ROUTER_AIDONEXT_COM_API_KEY=/{print $2; exit}' "$HOME/.hermes/.env")

admin() { # json body
  ssh -o BatchMode=yes vps-kantor "bash -s" <<EOS
set -euo pipefail
C=$C
JAR=\$(mktemp); BODY=\$(mktemp)
trap 'rm -f "\$JAR" "\$BODY"' EXIT
docker exec "\$C" node -e 'const fs=require("fs");fs.writeFileSync("/tmp/body.json",JSON.stringify({password:process.env.INITIAL_PASSWORD}),{mode:0o600})'
docker cp "\$C":/tmp/body.json "\$BODY" >/dev/null
docker exec "\$C" rm -f /tmp/body.json
curl -s -o /dev/null -c "\$JAR" -H 'Content-Type: application/json' --data-binary @"\$BODY" http://127.0.0.1:20128/api/auth/login
curl -s -b "\$JAR" -X PUT "http://127.0.0.1:20128/api/keys/$KID" -H 'Content-Type: application/json' -d '$1' -o /dev/null -w 'put=%{http_code}\n'
EOS
}

reset() {
  ssh -o BatchMode=yes vps-kantor "bash -s" <<EOS
set -euo pipefail
C=$C
JAR=\$(mktemp); BODY=\$(mktemp)
trap 'rm -f "\$JAR" "\$BODY"' EXIT
docker exec "\$C" node -e 'const fs=require("fs");fs.writeFileSync("/tmp/body.json",JSON.stringify({password:process.env.INITIAL_PASSWORD}),{mode:0o600})'
docker cp "\$C":/tmp/body.json "\$BODY" >/dev/null
docker exec "\$C" rm -f /tmp/body.json
curl -s -o /dev/null -c "\$JAR" -H 'Content-Type: application/json' --data-binary @"\$BODY" http://127.0.0.1:20128/api/auth/login
curl -s -b "\$JAR" -X POST "http://127.0.0.1:20128/api/keys/$KID/reset-budget" -o /dev/null -w 'reset=%{http_code}\n'
EOS
}

ask() {
  curl -s -o /tmp/b.txt -w '%{http_code}' https://9router.aidonext.com/v1/chat/completions \
    -H "Authorization: Bearer $KEY" -H 'Content-Type: application/json' \
    -d '{"model":"mmg/MiniMax-M3.1-Flash","max_tokens":10,"messages":[{"role":"user","content":"hi"}]}'
}

echo "-- limit=1 cent (spend already > 1)"; admin '{"budgetLimitCents":1}'
code=$(ask); echo "expect 402 -> http=$code body=$(head -c 160 /tmp/b.txt | tr -d '\n')"

echo "-- restore limit=200000"; admin '{"budgetLimitCents":200000}'; reset
code=$(ask); echo "expect 200 -> http=$code"
rm -f /tmp/b.txt

#!/bin/bash
# Negative test: prove the per-key RPM cap denies.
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

ask() {
  curl -s -o /tmp/r.txt -w '%{http_code}' https://9router.aidonext.com/v1/chat/completions \
    -H "Authorization: Bearer $KEY" -H 'Content-Type: application/json' \
    -d '{"model":"mmg/MiniMax-M3.1-Flash","max_tokens":5,"messages":[{"role":"user","content":"hi"}]}'
}

echo "-- set rpmLimit=2"; admin '{"rpmLimit":2}'
for i in 1 2 3 4; do echo "req$i http=$(ask)"; done

echo "-- restore rpmLimit=600"; admin '{"rpmLimit":600}'
echo "req-after-restore http=$(ask)"
rm -f /tmp/r.txt

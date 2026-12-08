#!/bin/bash
set -e
C=9router-dwdbsvhv321uo2u42bzbnpsn
BODY=$(mktemp)
JAR=$(mktemp)
trap 'rm -f "$BODY" "$JAR"' EXIT

docker exec "$C" node -e 'const fs=require("fs");fs.writeFileSync("/tmp/body.json",JSON.stringify({password:process.env.INITIAL_PASSWORD}),{mode:0o600})'
docker cp "$C":/tmp/body.json "$BODY" >/dev/null
docker exec "$C" rm -f /tmp/body.json

echo "health: $(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:20128/api/health)"
echo "login_page: $(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:20128/login)"
code=$(curl -s -o /tmp/login_out.json -w '%{http_code}' -c "$JAR" -H 'Content-Type: application/json' --data-binary @"$BODY" http://127.0.0.1:20128/api/auth/login)
echo "login_api: $code"
rm -f /tmp/login_out.json
echo "dashboard: $(curl -s -o /dev/null -w '%{http_code}' -b "$JAR" http://127.0.0.1:20128/dashboard/endpoint)"

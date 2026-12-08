#!/bin/bash
# Set per-key monthly budget + rpm/tpm caps via 9router's OWN API (owner session),
# then reset the spend counter so the monthly period starts clean.
# Caps are sized from measured peaks (30d): Rii 89 rpm / 8.1M tpm,
# claude-code-model-picker 62 rpm / 6.0M tpm, Cae 10 rpm / 2.0M tpm.
set -euo pipefail
C=9router-dwdbsvhv321uo2u42bzbnpsn
JAR=$(mktemp); BODY=$(mktemp)
trap 'rm -f "$JAR" "$BODY"' EXIT

docker exec "$C" node -e 'const fs=require("fs");fs.writeFileSync("/tmp/body.json",JSON.stringify({password:process.env.INITIAL_PASSWORD}),{mode:0o600})'
docker cp "$C":/tmp/body.json "$BODY" >/dev/null
docker exec "$C" rm -f /tmp/body.json

login=$(curl -s -o /dev/null -w '%{http_code}' -c "$JAR" -H 'Content-Type: application/json' --data-binary @"$BODY" http://127.0.0.1:20128/api/auth/login)
echo "login=$login"

apply() { # id limitCents rpm tpm
  local id="$1" lim="$2" rpm="$3" tpm="$4"
  echo "--- key $id limit=$lim rpm=$rpm tpm=$tpm"
  curl -s -b "$JAR" -X PUT "http://127.0.0.1:20128/api/keys/$id" \
    -H 'Content-Type: application/json' \
    -d "{\"budgetLimitCents\":$lim,\"budgetPeriod\":\"monthly\",\"rpmLimit\":$rpm,\"tpmLimit\":$tpm}" \
    -o /tmp/k.json -w 'put=%{http_code}\n'
  head -c 400 /tmp/k.json; echo
  curl -s -b "$JAR" -X POST "http://127.0.0.1:20128/api/keys/$id/reset-budget" \
    -o /tmp/kr.json -w 'reset=%{http_code}\n'
  head -c 300 /tmp/kr.json; echo
  rm -f /tmp/k.json /tmp/kr.json
}

apply bc46ceb9-4b22-43dc-aa9c-232e58b4a45a 200000 600 30000000   # Rii
apply 722c8ca3-a74d-4678-867c-db4e93bb28bf 120000 300 25000000   # claude-code-model-picker
apply 14d40f1e-0fe3-4cc3-9ecf-b1e7bf979f95  20000 100  8000000   # Cae

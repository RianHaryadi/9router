#!/bin/bash
# Enable prompt inspection (owner-only toggle) so Usage -> Request Details
# shows the stored prompt/response bodies instead of {"redacted": true}.
set -euo pipefail
C=9router-dwdbsvhv321uo2u42bzbnpsn
JAR=$(mktemp); BODY=$(mktemp)
trap 'rm -f "$JAR" "$BODY"' EXIT

docker exec "$C" node -e 'const fs=require("fs");fs.writeFileSync("/tmp/body.json",JSON.stringify({password:process.env.INITIAL_PASSWORD}),{mode:0o600})'
docker cp "$C":/tmp/body.json "$BODY" >/dev/null
docker exec "$C" rm -f /tmp/body.json
curl -s -o /dev/null -c "$JAR" -H 'Content-Type: application/json' --data-binary @"$BODY" http://127.0.0.1:20128/api/auth/login

echo "-- before"
curl -s -b "$JAR" http://127.0.0.1:20128/api/settings | python3 -c "import json,sys;d=json.load(sys.stdin);print('promptInspectionEnabled =',d.get('promptInspectionEnabled'))"

echo "-- patch"
curl -s -b "$JAR" -X PATCH http://127.0.0.1:20128/api/settings \
  -H 'Content-Type: application/json' -d '{"promptInspectionEnabled":true}' \
  -o /tmp/s.json -w 'patch=%{http_code}\n'
python3 -c "import json;d=json.load(open('/tmp/s.json'));print('promptInspectionEnabled =',d.get('promptInspectionEnabled'))" 2>/dev/null || head -c 200 /tmp/s.json
rm -f /tmp/s.json

echo "-- after (readback)"
curl -s -b "$JAR" http://127.0.0.1:20128/api/settings | python3 -c "import json,sys;d=json.load(sys.stdin);print('promptInspectionEnabled =',d.get('promptInspectionEnabled'))"

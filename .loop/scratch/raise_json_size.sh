#!/bin/bash
# Raise the request-detail body size cap so the stored prompt/response are NOT
# truncated to a 200-char preview, and report DB size before/after.
set -euo pipefail
C=9router-dwdbsvhv321uo2u42bzbnpsn
JAR=$(mktemp); BODY=$(mktemp)
trap 'rm -f "$JAR" "$BODY"' EXIT

docker exec "$C" node -e 'const fs=require("fs");fs.writeFileSync("/tmp/body.json",JSON.stringify({password:process.env.INITIAL_PASSWORD}),{mode:0o600})'
docker cp "$C":/tmp/body.json "$BODY" >/dev/null
docker exec "$C" rm -f /tmp/body.json
curl -s -o /dev/null -c "$JAR" -H 'Content-Type: application/json' --data-binary @"$BODY" http://127.0.0.1:20128/api/auth/login

D=/data/coolify/services/dwdbsvhv321uo2u42bzbnpsn
echo "db before: $(du -h $D/data/db/data.sqlite | cut -f1)"

curl -s -b "$JAR" -X PATCH http://127.0.0.1:20128/api/settings \
  -H 'Content-Type: application/json' \
  -d '{"observabilityMaxJsonSize":1024}' -o /tmp/s.json -w 'patch=%{http_code}\n'
python3 -c "import json;d=json.load(open('/tmp/s.json'));print('observabilityMaxJsonSize =',d.get('observabilityMaxJsonSize'))"
rm -f /tmp/s.json

echo "-- readback"
curl -s -b "$JAR" http://127.0.0.1:20128/api/settings | python3 -c "import json,sys;d=json.load(sys.stdin);print('observabilityMaxJsonSize =',d.get('observabilityMaxJsonSize'),'maxRecords =',d.get('observabilityMaxRecords'))"

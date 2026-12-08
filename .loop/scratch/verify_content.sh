#!/bin/bash
# Verify the request-details API now returns content (not redacted).
set -euo pipefail
C=9router-dwdbsvhv321uo2u42bzbnpsn
JAR=$(mktemp); BODY=$(mktemp)
trap 'rm -f "$JAR" "$BODY"' EXIT

docker exec "$C" node -e 'const fs=require("fs");fs.writeFileSync("/tmp/body.json",JSON.stringify({password:process.env.INITIAL_PASSWORD}),{mode:0o600})'
docker cp "$C":/tmp/body.json "$BODY" >/dev/null
docker exec "$C" rm -f /tmp/body.json
curl -s -o /dev/null -c "$JAR" -H 'Content-Type: application/json' --data-binary @"$BODY" http://127.0.0.1:20128/api/auth/login

curl -s -b "$JAR" "http://127.0.0.1:20128/api/usage/request-details?page=1&pageSize=3&includeContent=1" -o /tmp/rd.json
python3 - <<'PY'
import json
d=json.load(open('/tmp/rd.json'))
print("contentIncluded =", d.get("contentIncluded"))
for det in d.get("details",[])[:3]:
    req=det.get("request") or {}
    resp=det.get("response") or {}
    print("---", det.get("model"))
    print("  request keys:", list(req.keys()) if isinstance(req,dict) else type(req))
    if isinstance(req,dict) and "_truncated" in req:
        print("  request TRUNCATED, orig size:", req.get("_originalSize"), "preview len:", len(req.get("_preview","")))
    msgs = req.get("messages") if isinstance(req,dict) else None
    if msgs: print("  messages:", len(msgs), "first role:", msgs[0].get("role"))
    print("  response.content:", repr(str(resp.get("content"))[:80]))
    print("  response.thinking len:", len(str(resp.get("thinking") or "")))
PY
rm -f /tmp/rd.json

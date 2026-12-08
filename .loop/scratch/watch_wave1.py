#!/usr/bin/env python3
"""Bounded wave watcher for 9router fork work packages.

Polls herdr agent status + artifact presence. Emits transitions only.
Never dispatches, never edits source.
"""
import json
import os
import subprocess
import sys
import time

REPO = "/home/kennyh/Documents/9router"
ARTIFACTS = {
    "worker-notify2": f"{REPO}/.loop/tasks/WP1.result.md",
    "worker-routing2": f"{REPO}/.loop/tasks/WP2.result.md",
    "worker-secrets2": f"{REPO}/.loop/tasks/WP3.result.md",
    "worker-ops2": f"{REPO}/.loop/tasks/WP4.result.md",
    "worker-observe": f"{REPO}/.loop/tasks/WP5.result.md",
}
DEADLINE_MIN = int(os.environ.get("WATCH_DEADLINE_MIN", "75"))
POLL_SEC = int(os.environ.get("WATCH_POLL_SEC", "60"))


def agent_status():
    try:
        out = subprocess.run(
            ["herdr", "agent", "list"],
            capture_output=True, text=True, timeout=30, cwd=REPO,
        ).stdout
        data = json.loads(out)
        st = {}
        for a in data.get("result", {}).get("agents", []):
            n = a.get("name")
            if n in ARTIFACTS:
                st[n] = a.get("agent_status")
        return st
    except Exception as e:
        return {"__error__": str(e)}


def artifact_state(path):
    if not os.path.exists(path):
        return None
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            head = f.read(400)
    except Exception as e:
        return f"unreadable: {e}"
    mtime = os.path.getmtime(path)
    size = os.path.getsize(path)
    return {"mtime": mtime, "size": size, "status_done": "STATUS: done" in head}


def main():
    deadline = time.time() + DEADLINE_MIN * 60
    prev = {}
    while time.time() < deadline:
        st = agent_status()
        line = []
        done = 0
        for name, path in ARTIFACTS.items():
            s = st.get(name, "?")
            art = artifact_state(path)
            has = art is not None
            ok = bool(has and isinstance(art, dict) and art.get("status_done"))
            if ok:
                done += 1
            key = (s, has, ok)
            if prev.get(name) != key:
                line.append(f"{name}: status={s} artifact={'yes' if has else 'no'} done={ok}")
            prev[name] = key
        if line:
            print(f"[{time.strftime('%H:%M:%S')}] " + " | ".join(line), flush=True)
        if done == len(ARTIFACTS):
            print(f"[{time.strftime('%H:%M:%S')}] ALL {len(ARTIFACTS)} artifacts done", flush=True)
            return 0
        time.sleep(POLL_SEC)
    print(f"[{time.strftime('%H:%M:%S')}] deadline reached", flush=True)
    return 1


if __name__ == "__main__":
    sys.exit(main())

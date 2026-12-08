#!/usr/bin/env python3
"""Bounded watcher for the fork.19 wave (C1 build/publish, C2 deploy).

Signals only: prints state transitions and exits 0 when every required artifact
exists with STATUS: done, or 2 on a blocked pane, 3 on timeout.
"""
import json
import re
import subprocess
import sys
import time
from pathlib import Path

REPO = Path("/home/kennyh/Documents/9router")
TASKS = {
    "C1": {"pane": "w21:p2", "artifact": REPO / ".loop/tasks/C1-image-fork19.result.md"},
}
DEADLINE = time.time() + 4 * 3600
POLL = 45


def agent_states():
    q = subprocess.run(["herdr", "agent", "list"], cwd=str(REPO), text=True, capture_output=True)
    if q.returncode:
        return None
    try:
        agents = json.loads(q.stdout)["result"]["agents"]
    except Exception:
        return None
    return {a["pane_id"]: a for a in agents}


def artifact_status(path):
    if not path.exists() or path.stat().st_size < 100:
        return None
    try:
        text = path.read_text(errors="replace")
    except Exception:
        return None
    m = re.search(r"^\s*STATUS:\s*([a-zA-Z]+)", text, re.M)
    if not m:
        return None
    return m.group(1).lower()


def main():
    last = {}
    while time.time() < DEADLINE:
        states = agent_states()
        if states is None:
            print("WATCH: agent list unavailable", flush=True)
            time.sleep(POLL)
            continue
        done = True
        for name, cfg in TASKS.items():
            pane = cfg["pane"]
            a = states.get(pane)
            status = artifact_status(cfg["artifact"])
            pane_status = (a or {}).get("agent_status", "missing")
            key = (pane_status, status)
            if last.get(name) != key:
                print(f"{name} pane={pane_status} artifact={status}", flush=True)
                last[name] = key
            if status in ("done", "blocked"):
                if status == "blocked":
                    print(f"{name}_BLOCKED", flush=True)
                    return 2
                continue
            done = False
            if pane_status in ("blocked", "missing"):
                print(f"{name}_PANE_{pane_status.upper()}", flush=True)
                return 2
        if done:
            print("WAVE_READY", flush=True)
            return 0
        time.sleep(POLL)
    print("WAVE_TIMEOUT", flush=True)
    return 3


if __name__ == "__main__":
    sys.exit(main())

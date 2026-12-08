import json,subprocess,time
from pathlib import Path
R=Path('/home/kennyh/Documents/9router'); F=R/'.loop/tasks/T8-release-unblock.result.md'; start=F.stat().st_mtime if F.exists() else 0; end=time.time()+2400; last=None
while time.time()<end:
 p=subprocess.run(['herdr','agent','list'],cwd=R,text=True,capture_output=True)
 if p.returncode: print('BLOCKED list',flush=True); raise SystemExit(2)
 aa={a['pane_id']:a for a in json.loads(p.stdout)['result']['agents']}; a=aa.get('w1T:p6'); s='missing' if not a else a.get('agent_status','unknown'); fresh=F.exists() and F.stat().st_size>100 and F.stat().st_mtime>start; z=F.stat().st_size if F.exists() else 0
 if last!=(s,fresh,z): print(f'w1T:p6 status={s} fresh={fresh} bytes={z}',flush=True); last=(s,fresh,z)
 if not a or s=='blocked': print('BLOCKED w1T:p6',flush=True); raise SystemExit(2)
 if fresh and s in ('done','idle'): print('T8_OPENCODE_READY',flush=True); raise SystemExit(0)
 time.sleep(20)
print('T8_OPENCODE_TIMEOUT',flush=True); raise SystemExit(3)

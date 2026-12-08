import json,subprocess,time
from pathlib import Path
R=Path('/home/kennyh/Documents/9router'); F=R/'.loop/tasks/T8-release-unblock.result.md'; end=time.time()+3600; last=None
while time.time()<end:
 p=subprocess.run(['herdr','agent','list'],cwd=R,text=True,capture_output=True)
 if p.returncode: print('BLOCKED list',flush=True); raise SystemExit(2)
 aa={a['pane_id']:a for a in json.loads(p.stdout)['result']['agents']}; a=aa.get('w1T:p5'); s='missing' if not a else a.get('agent_status','unknown'); e=F.exists() and F.stat().st_size>100; z=F.stat().st_size if e else 0
 if last!=(s,e,z): print(f'w1T:p5 status={s} artifact={e} bytes={z}',flush=True); last=(s,e,z)
 if not a or s=='blocked': print('BLOCKED w1T:p5',flush=True); raise SystemExit(2)
 if e and s in ('done','idle'): print('T8_UNBLOCK_READY',flush=True); raise SystemExit(0)
 time.sleep(30)
print('T8_UNBLOCK_TIMEOUT',flush=True); raise SystemExit(3)

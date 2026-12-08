import json, subprocess, time
from pathlib import Path
R=Path('/home/kennyh/Documents/9router'); targets={'w1T:p2':R/'.loop/tasks/T8-release-publish.result.md','w1T:p3':R/'.loop/tasks/T8-vps-preflight.result.md'}; end=time.time()+2400; last={}
while time.time()<end:
 p=subprocess.run(['herdr','agent','list'],cwd=R,text=True,capture_output=True)
 if p.returncode: print('BLOCKED list',flush=True); raise SystemExit(2)
 aa={x['pane_id']:x for x in json.loads(p.stdout)['result']['agents']}; ok=True
 for pane,path in targets.items():
  a=aa.get(pane); s='missing' if not a else a.get('agent_status','unknown'); e=path.exists() and path.stat().st_size>100; z=path.stat().st_size if e else 0
  if last.get(pane)!=(s,e,z): print(f'{pane} status={s} artifact={e} bytes={z}',flush=True); last[pane]=(s,e,z)
  if not a or s=='blocked': print(f'BLOCKED {pane}',flush=True); raise SystemExit(2)
  ok &= e and s in ('done','idle')
 if ok: print('T8_GATES_READY',flush=True); raise SystemExit(0)
 time.sleep(30)
print('T8_GATES_TIMEOUT',flush=True); raise SystemExit(3)

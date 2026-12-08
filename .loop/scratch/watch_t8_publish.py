import json,subprocess,time
from pathlib import Path
R=Path('/home/kennyh/Documents/9router'); T={'w1T:p2':R/'.loop/tasks/T8-release-publish.result.md','w1T:p4':R/'.loop/tasks/T8-dockerhub-publish.result.md'}; start={p:(f.stat().st_mtime if f.exists() else 0) for p,f in T.items()}; end=time.time()+3600; last={}
while time.time()<end:
 q=subprocess.run(['herdr','agent','list'],cwd=R,text=True,capture_output=True)
 if q.returncode: print('BLOCKED list',flush=True); raise SystemExit(2)
 aa={a['pane_id']:a for a in json.loads(q.stdout)['result']['agents']}; ok=True
 for p,f in T.items():
  a=aa.get(p); s='missing' if not a else a.get('agent_status','unknown'); fresh=f.exists() and f.stat().st_size>100 and f.stat().st_mtime>start[p]; z=f.stat().st_size if f.exists() else 0
  if last.get(p)!=(s,fresh,z): print(f'{p} status={s} fresh={fresh} bytes={z}',flush=True); last[p]=(s,fresh,z)
  if not a or s=='blocked': print(f'BLOCKED {p}',flush=True); raise SystemExit(2)
  ok &= fresh and s in ('done','idle')
 if ok: print('T8_PUBLISH_READY',flush=True); raise SystemExit(0)
 time.sleep(30)
print('T8_PUBLISH_TIMEOUT',flush=True); raise SystemExit(3)

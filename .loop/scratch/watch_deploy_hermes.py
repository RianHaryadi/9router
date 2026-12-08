import time
from pathlib import Path
F=Path('/home/kennyh/Documents/9router/.loop/tasks/T8-vps-deploy.result.md'); start=F.stat().st_mtime if F.exists() else 0; end=time.time()+2400; last=None
while time.time()<end:
 fresh=F.exists() and F.stat().st_size>2000 and F.stat().st_mtime>start; state=(fresh,F.stat().st_size if F.exists() else 0,F.stat().st_mtime if F.exists() else 0)
 if state!=last: print(f'artifact fresh={fresh} bytes={state[1]}',flush=True); last=state
 if fresh: print('DEPLOY_HERMES_READY',flush=True); raise SystemExit(0)
 time.sleep(20)
print('DEPLOY_HERMES_TIMEOUT',flush=True); raise SystemExit(3)

from pathlib import Path
import subprocess,re,json,hashlib,sys
R=Path(__file__).resolve().parents[1]
files=subprocess.check_output(['git','ls-files','-z'],cwd=R).decode().split('\0');files=[f for f in files if f]
errors=[]
if not files:errors.append('No tracked source to audit')
for name in files:
 p=R/name
 if any(part in ['build','.godot','__pycache__'] for part in p.relative_to(R).parts) or name.endswith(('.keystore','.jks','.b64','.private.txt')):errors.append(name+': private/build file tracked')
 if not p.exists():errors.append(name+': missing');continue
 if p.suffix.lower() in ['.gd','.json','.cfg','.godot','.py','.md','.yml','.txt','.html','.xml','.gradle']:
  s=p.read_text(encoding='utf-8',errors='replace')
  if re.search(r'(?:gh[pousr]_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{50,}|-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----)',s):errors.append(name+': secret-like material')
  if re.search(r'ca-app-pub-(?!3940256099942544)[0-9]{16}',s):errors.append(name+': non-test AdMob ID')
cfg=json.loads((R/'platform/config.json').read_text());pgs=cfg['play_games']
if pgs['enabled'] or pgs['game_id'] or any(pgs['achievements'].values()) or any(pgs['leaderboards'].values()):errors.append('Production Play Games mappings unexpectedly enabled')
if not cfg['admob']['test_mode']:errors.append('Ad test mode disabled')
report=dict(tracked_files=len(files),errors=errors,scope='Tracked source paths, secret signatures and test-only platform configuration; no raw user data selected')
(R/'build').mkdir(exist_ok=True);(R/'build/source-audit.json').write_text(json.dumps(report,indent=2));print(json.dumps(report,indent=2));sys.exit(bool(errors))

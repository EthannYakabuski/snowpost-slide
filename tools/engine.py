from pathlib import Path
import subprocess,sys,os,json
R=Path(__file__).resolve().parents[1]
godot=os.environ.get('GODOT',str(Path.home()/'Desktop/Godot_v4.5.1-stable_win64.exe') if os.name=='nt' else 'godot')
args=sys.argv[1:]
label=args.pop(0)
log=R/'build'/f'{label}.log';log.parent.mkdir(exist_ok=True)
(log.parent/'.gdignore').touch()
run=subprocess.run([godot,'--headless','--path',str(R),'--log-file',str(log),*args],cwd=R,text=True,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=900)
text=run.stdout+'\n'+(log.read_text(errors='replace') if log.exists() else '')
errors=[line for line in text.splitlines() if any(k in line for k in ['SCRIPT ERROR','Parse Error','Assertion failed','ERROR:','instances leaked','resources still in use']) and 'Failed to read the root certificate store' not in line]
print('\n'.join(dict.fromkeys(errors)) if errors else f'{label}: PASS (engine exit {run.returncode})')
if errors:print(text[-12000:])
sys.exit(1 if errors or run.returncode else 0)

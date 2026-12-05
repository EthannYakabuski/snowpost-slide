"""Ordinary Android input and unmodified framebuffer capture on a specified emulator.
No save writes, gameplay commands, reward injection or hidden model controls.
"""
from pathlib import Path
import subprocess,json,sys,hashlib,datetime,struct,math,time
R=Path(__file__).resolve().parents[1]
ADB=Path.home()/'AppData/Local/Android/Sdk/platform-tools/adb.exe'
SERIAL='emulator-5572';PKG='com.piledrivegames.snowpostslide'
APK=R/'build/android/snowpost-slide-test.apk'
LOG=R/'build/qa';LOG.mkdir(parents=True,exist_ok=True)
def adb(args,binary=False):
 r=subprocess.run([str(ADB),'-s',SERIAL,*args],stdout=subprocess.PIPE,stderr=subprocess.PIPE,timeout=90)
 if r.returncode: raise RuntimeError(r.stderr.decode(errors='replace'))
 return r.stdout if binary else r.stdout.decode(errors='replace')
def observe():
 for attempt in range(8):
  try: return json.loads(adb(['shell','run-as',PKG,'cat','files/runtime-observation.json']))
  except json.JSONDecodeError:
   if attempt==7: raise
   time.sleep(.05)
def capture(name):
 data=adb(['exec-out','screencap','-p'],True)
 assert data[:8]==b'\x89PNG\r\n\x1a\n'
 path=LOG/(name+'.png');path.write_bytes(data)
 width,height=struct.unpack('>II',data[16:24])
 installed=adb(['shell','pm','path',PKG]).strip().removeprefix('package:')
 installed_hash=adb(['shell','sha256sum',installed]).split()[0]
 receipt=dict(file=str(path.relative_to(R)),width=width,height=height,source='unmodified Android emulator framebuffer',serial=SERIAL,utc=datetime.datetime.now(datetime.timezone.utc).isoformat(),apk_sha256=installed_hash,png_sha256=hashlib.sha256(data).hexdigest())
 try: receipt['observation']=observe()
 except Exception as e: receipt['observation_error']=str(e)
 path.with_suffix('.json').write_text(json.dumps(receipt,indent=2))
 print(json.dumps({k:v for k,v in receipt.items() if k!='observation'}))
def input_cmd(args):
 (LOG/('action-'+str(time.time_ns())+'.json')).write_text(json.dumps(dict(command=['adb','-s',SERIAL,'shell','input',*args],utc=datetime.datetime.now(datetime.timezone.utc).isoformat())))
 print(adb(['shell','input',*args]))
if __name__=='__main__':
 action=sys.argv[1]
 if action=='install':
  print(adb(['install','-r',str(APK)]));print(adb(['shell','am','start','-n',PKG+'/com.godot.game.GodotApp']))
 elif action=='observe': print(json.dumps(observe(),indent=2))
 elif action=='capture': capture(sys.argv[2])
 elif action=='tap': input_cmd(['tap',sys.argv[2],sys.argv[3]])
 elif action=='key': input_cmd(['keyevent',sys.argv[2]])
 elif action=='drag': input_cmd(['swipe',*sys.argv[2:6],sys.argv[6] if len(sys.argv)>6 else '600'])
 elif action=='loop':
  cx,cy,rx,ry=map(float,sys.argv[2:6]);steps=20
  points=[(round(cx+rx*math.cos(math.tau*i/steps)),round(cy+ry*math.sin(math.tau*i/steps))) for i in range(steps+1)]
  commands=['input motionevent DOWN %d %d'%points[0]]+['input motionevent MOVE %d %d'%p for p in points[1:]]+['input motionevent UP %d %d'%points[-1]]
  (LOG/('action-'+str(time.time_ns())+'.json')).write_text(json.dumps(dict(kind='ordinary touch loop',points=points,serial=SERIAL)))
  print(adb(['shell','; '.join(commands)]))
 elif action=='restart':
  print(adb(['shell','am','force-stop',PKG]));print(adb(['shell','am','start','-n',PKG+'/com.godot.game.GodotApp']))
 else: raise SystemExit('Unknown bounded QA action')
 

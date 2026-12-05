"""Build with installed Godot 4.5.1 and SDK; isolated disposable debug signing."""
from pathlib import Path
import os,sys,subprocess,hashlib,json
R=Path(__file__).resolve().parents[1]
target=sys.argv[1] if len(sys.argv)>1 else 'Web'
env=os.environ.copy()
def run(args): subprocess.run([str(a) for a in args],cwd=R,env=env,check=True)
run([sys.executable,'tools/engine.py','import','--editor','--import','--quit'])
if target=='Web':
 out=R/'build/site/play/index.html';out.parent.mkdir(parents=True,exist_ok=True)
 run([sys.executable,'tools/engine.py','export-web','--export-release','Web',out])
else:
 source=Path(os.environ.get('APPDATA',''))/'Godot/export_templates/4.5.1.stable/android_source.zip'
 if not source.exists(): source=Path(os.environ['ANDROID_TEMPLATE'])
 run([sys.executable,'platform/prepare_android.py','--template',source])
 signing=R/'build/signing';signing.mkdir(parents=True,exist_ok=True)
 key=signing/'debug.keystore'
 java=Path(os.environ.get('JAVA_HOME',r'C:\Program Files\Java\jdk-17'))
 if not key.exists():
  run([java/'bin/keytool.exe' if os.name=='nt' else java/'bin/keytool','-genkeypair','-keystore',key,'-storepass','android','-alias','androiddebugkey','-keypass','android','-dname','CN=Android Debug,O=Android,C=US','-keyalg','RSA','-keysize','2048','-validity','10000','-noprompt'])
 env.update(GODOT_ANDROID_KEYSTORE_DEBUG_PATH=str(key),GODOT_ANDROID_KEYSTORE_DEBUG_USER='androiddebugkey',GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD='android',JAVA_HOME=str(java),GRADLE_OPTS='-Dorg.gradle.daemon=false')
 env['GRADLE_USER_HOME']=str(R/'build/gradle')
 out=R/('build/android/snowpost-slide-test.apk' if target=='Android Test APK' else 'build/android/snowpost-slide-debug.aab')
 out.parent.mkdir(parents=True,exist_ok=True)
 run([sys.executable,'tools/engine.py','export-'+target.replace(' ','-').lower(),'--export-debug',target,out])
if not out.is_file() or out.stat().st_size < (500 if target=='Web' else 10000): raise SystemExit('Missing or empty build output')
if target=='Web':
 for suffix in ['.wasm','.pck','.js']:
  if not out.with_suffix(suffix).is_file() or out.with_suffix(suffix).stat().st_size<1000:raise SystemExit('Missing Web runtime '+suffix)
receipt={'file':str(out.relative_to(R)),'bytes':out.stat().st_size,'sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'target':target}
(out.parent/(out.name+'.json')).write_text(json.dumps(receipt,indent=2))
print(json.dumps(receipt))

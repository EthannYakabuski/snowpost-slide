"""Package intended tracked source and bounded exports; never archives caches or keys."""
from pathlib import Path
import subprocess,zipfile,hashlib,json,shutil,datetime
R=Path(__file__).resolve().parents[1]
out=R/'build/delivery';out.mkdir(parents=True,exist_ok=True)
free=shutil.disk_usage(R).free
assert free>3*1024**3,f'Packaging requires 3 GiB free; found {free} bytes'
tracked=[x for x in subprocess.check_output(['git','ls-files','-z'],cwd=R).decode().split('\0') if x]
files={('source/'+x):R/x for x in tracked}
for name in ['.github/workflows/ci.yml']:
    if (R/name).is_file():files['source/'+name]=R/name
for folder,prefix in [('build/site','web-and-review'),('build/android','android')]:
    for p in (R/folder).rglob('*'):
        if p.is_file():files[prefix+'/'+p.relative_to(R/folder).as_posix()]=p
for name in ['model-tests.json','ui-tests.json','platform-fixtures.json','runtime-verification.json','web-validation.json','source-audit.json','hosted-ci.json','handoff.json']:
    p=R/'build'/name
    if p.exists():files['verification/'+name]=p
if (R/'build/START_HERE.md').exists():files['START_HERE.md']=R/'build/START_HERE.md'
for name in files:
    assert not any(x in name.split('/') for x in ['.git','.godot','gradle','signing','userdata','__pycache__'])
    assert not name.endswith(('.keystore','.jks','.b64','.private.txt'))
manifest={name:{'bytes':p.stat().st_size,'sha256':hashlib.sha256(p.read_bytes()).hexdigest()} for name,p in sorted(files.items())}
path=out/'snowpost-slide-delivery.zip'
with zipfile.ZipFile(path,'w',zipfile.ZIP_DEFLATED,compresslevel=6) as z:
    for name,p in sorted(files.items()):z.write(p,name)
    z.writestr('MANIFEST.json',json.dumps(manifest,indent=2))
with zipfile.ZipFile(path) as z:
    assert z.testzip() is None
    for name,item in manifest.items():assert hashlib.sha256(z.read(name)).hexdigest()==item['sha256']
receipt={'file':str(path.relative_to(R)),'bytes':path.stat().st_size,'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'entries':len(files)+1,'crc_and_all_entry_sha256_verified':True,'free_before_bytes':free,'free_after_bytes':shutil.disk_usage(R).free,'created_utc':datetime.datetime.now(datetime.timezone.utc).isoformat()}
path.with_suffix('.json').write_text(json.dumps(receipt,indent=2));print(json.dumps(receipt,indent=2))

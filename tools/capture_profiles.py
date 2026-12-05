"""Capture six real frames using one existing task-owned emulator session.
Labels describe logical profiles, never physical devices. No save modifications.
"""
import native_walkthrough as n
import time,json,sys,shutil,hashlib,struct
from pathlib import Path
R=Path(__file__).resolve().parents[1]
def publish(name,profile,dpi):
    src=R/'build/qa'/(name+'.png');d=json.loads(src.with_suffix('.json').read_text())
    dest=R/'marketing/screenshots';dest.mkdir(parents=True,exist_ok=True)
    target=dest/(name+'.png');shutil.copy2(src,target)
    data={k:d[k] for k in ['width','height','source','utc','apk_sha256','png_sha256']}
    data.update(file=target.relative_to(R).as_posix(),profile=profile,density_dpi=dpi,screen=d.get('observation',{}).get('screen'),physical_device_validation=False)
    assert hashlib.sha256(target.read_bytes()).hexdigest()==data['png_sha256']
    target.with_suffix('.json').write_text(json.dumps(data,indent=2))
def capture(label,profile,dpi):
    name=profile+'-'+label;n.record(name);publish(name,profile,dpi)
if __name__=='__main__':
    profile=sys.argv[1]
    if profile=='phone':
        for name in ['native-profile-persisted','final-phone-play','native-route-win','native-workshop','native-journal','native-map']:publish(name,'phone',440)
    else:
        w,h,dpi=(1200,1920,320) if profile=='tablet-7' else (1600,2560,300)
        n.q.adb(['shell','am','force-stop',n.q.PKG])
        n.q.adb(['shell','wm','size',f'{w}x{h}']);n.q.adb(['shell','wm','density',str(dpi)])
        n.restart();time.sleep(2)
        # Standard API30 status/navigation bars; actual full framebuffer dimensions
        # are asserted below, and each profile is visually checked before curation.
        n.Y=round(24*dpi/160);bottom=round(48*dpi/160);n.S=min(w/540,(h-n.Y-bottom)/960);n.X=(w-540*n.S)/2
        assert n.obs()['screen']=='home'
        capture('home',profile,dpi)
        n.click('Winter routes');capture('routes',profile,dpi);n.click('Home')
        n.click('Sled workshop');capture('workshop',profile,dpi);n.click('Home')
        n.click('Postal journal');capture('journal',profile,dpi);n.click('Home')
        n.click('Daily post');capture('daily',profile,dpi);n.click("Play today's route");capture('play',profile,dpi)
        for p in (R/'marketing/screenshots').glob(profile+'-*.png'):
            assert struct.unpack('>II',p.read_bytes()[16:24])==(w,h)
    print('Captured and hashed',profile,flush=True)

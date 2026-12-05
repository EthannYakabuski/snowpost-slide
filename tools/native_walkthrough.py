"""Ordinary adb touch walkthrough. Observation is read-only; never changes saves."""
import android_qa as q
import time,json,sys
from pathlib import Path
S=1722/960; X=(1080-540*S)/2; Y=66
def obs():return q.observe()
def point(x,y):return str(round(X+x*S)),str(round(Y+y*S))
def click(label,index=0):
    matches=[b for b in obs()['buttons'] if b['text']==label]
    assert len(matches)>index,(label,obs()['screen'],obs()['buttons'])
    x,y,w,h=matches[index]['rect'];q.input_cmd(['tap',*point(x+w/2,y+h/2)]);time.sleep(.8)
def shot(pull):
    q.input_cmd(['swipe',*point(270,715),*point(270-pull[0],715-pull[1]),'650']);time.sleep(3)
def record(name):
    q.capture(name);return obs()
def restart():
    q.adb(['shell','am','force-stop',q.PKG]);q.adb(['shell','am','start','-n',q.PKG+'/com.godot.game.GodotApp']);time.sleep(6)
if __name__=='__main__':
    phase=sys.argv[1]
    if phase=='menus':
        before=obs()['coins'];click('Collect daily gift');after=obs()['coins'];assert after>before
        click('Gift collected today');assert obs()['coins']==after
        record('native-daily-claimed');click('Home');click('Sled workshop');click('100 stamps',0)
        assert obs()['upgrades']==[1,0,0];assert obs()['coins']==after-100
        record('native-workshop');restart();assert obs()['screen']=='home' and obs()['upgrades']==[1,0,0] and obs()['coins']==after-100
        record('native-profile-persisted');click('Postal journal');record('native-journal')
        for _ in range(4):click('Next')
        record('native-leaderboards');click('Home');click('Settings')
        click('Music: On');click('Play Games sign in');record('native-pgs-placeholder');click('Cloud achievements');click('Cloud leaderboards');click('Ad privacy options');record('native-settings')
        click('Home');click('Winter routes');record('native-map');click('Route 2')
        shot((0,-20));click('Pause');record('native-pause');restart();click('Continue saved route');assert obs()['screen']=='pause' and obs()['model']['used']==1
        record('native-active-restored');click('Resume delivery')
        for _ in range(4):shot((0,-20))
        assert obs()['model']['status']=='lost';record('native-loss');click('Watch ad: 2 extra parcels');record('native-reward-open')
    elif phase=='reward-observe':record('native-reward-after')
    else:raise SystemExit('Unknown walkthrough phase')

from pathlib import Path
import json,math,wave,struct
R=Path(__file__).resolve().parents[1]
districts=['Pine Post','Bluebell Pond','Copper Bridge','Snowcap Lane','Twilight Reach','Aurora Station']
names=['First Letter','Three Warm Wishes','The Long Glide','Left Bank','Across the Pond','Special Delivery']
patterns=[[(270,350),(180,420),(355,300)],[(160,350),(380,330),(270,250)],[(365,430),(150,280),(310,310)],[(180,250),(350,350),(240,400)],[(390,285),(160,390),(285,240)],[(130,320),(370,250),(260,380)]]
levels=[]
for chapter in range(6):
 for n in range(6):
  targets=[[x+(chapter%3-1)*8,y+chapter*4] for x,y in patterns[n]]
  # Obstacles are deliberately outside each direct delivery corridor; bank shots are optional mastery.
  candidates=[(105,520,23),(435,490,25),(110,245,24),(430,640,22),(105,650,22),(430,235,25)]
  rocks=[]
  for rock in candidates:
   x,y,r=rock;clear=True
   for tx,ty in targets:
    dx,dy=tx-270,ty-715;t=max(0,min(1,((x-270)*dx+(y-715)*dy)/(dx*dx+dy*dy)))
    if math.hypot(x-270-t*dx,y-715-t*dy)<r+58:clear=False
   if clear and len(rocks)<min(4,chapter+int(n>2)):rocks.append(list(rock))
  levels.append(dict(id=chapter*6+n+1,name=names[n],district=districts[chapter],chapter=chapter,targets=targets,rocks=rocks,radius=55-chapter*3,solution_pulls=[[round((x-270)/math.hypot(x-270,y-715)*math.sqrt(420*math.hypot(x-270,y-715))/4,4),round((y-715)/math.hypot(x-270,y-715)*math.sqrt(420*math.hypot(x-270,y-715))/4,4)] for x,y in targets]))
(R/'game/levels.json').write_text(json.dumps(levels,indent=2))
entries=[('first_post','First Post','Complete your first route.','wins',1,False,5),('pine_post','Pine Postmaster','Complete six campaign routes.','campaign',6,False,20),('winter_network','Winter Network','Complete all 36 campaign routes.','campaign',36,False,100),('warm_wishes','Warm Wishes','Deliver 10 parcels.','deliveries',10,True,10),('mail_bag','Full Mailbag','Deliver 50 parcels.','deliveries',50,True,20),('postal_hero','Postal Hero','Deliver 200 parcels.','deliveries',200,True,50),('first_bank','Off the Rails','Make 10 rail or rock bounces.','banks',10,True,10),('bank_master','Bank Master','Make 100 rail or rock bounces.','banks',100,True,40),('on_target','On the Button','Stop within 15 pixels of a target.','bullseyes',1,False,10),('dead_center','Dead Center','Land 25 bullseyes.','bullseyes',25,True,50),('three_stamps','Three Gold Stamps','Earn a three-star route.','perfect_routes',1,False,10),('special_service','Special Service','Earn 18 campaign stars.','total_stars',18,True,25),('golden_route','Golden Route','Earn 108 campaign stars.','total_stars',108,True,100),('tinkerer','Sled Tinkerer','Buy your first upgrade.','upgrades',1,False,10),('workshop','Winter Workshop','Buy 12 upgrade ranks.','upgrades',12,True,50),('courier','Trusted Courier','Reach postal rank 3.','level',3,False,15),('postmaster','Village Postmaster','Reach postal rank 6.','level',6,False,50),('daily_post','Daily Post','Finish one daily route.','daily',1,False,15),('daily_regular','Regular Service','Finish daily routes on seven dates.','daily',7,True,50),('night_shift','Night Shift','Score 1000 in an endless shift.','endless_best',1000,False,50)]
ach=[dict(id=k,name=n,description=d,metric=m,threshold=t,type='INCREMENTAL' if inc else 'STANDARD',steps=t if inc else 0,revealed=True,points=p) for k,n,d,m,t,inc,p in entries]
boards=[dict(id='postal_stars',name='Winter Route Stars',description='Total campaign stars',metric='total_stars'),dict(id='endless_post',name='Endless Postal Shift',description='Best endless score',metric='endless_best'),dict(id='postal_xp',name='Postmaster Experience',description='Lifetime postal XP',metric='xp')]
catalog=dict(schema=1,points_status='Proposed prototype points; not imported.',achievements=ach,leaderboards=boards)
for board in boards:board.update(order='LARGER_IS_BETTER',format='NUMERIC')
(R/'game/catalog.json').write_text(json.dumps(catalog,indent=2))
p=R/'platform/config.json';cfg=json.loads(p.read_text());cfg['play_games']['achievements']={a['id']:'' for a in ach};cfg['play_games']['leaderboards']={a['id']:'' for a in boards};p.write_text(json.dumps(cfg,indent=2))
# Original vector icon system: unique emblem geometry, rank and palette for each record.
for i,a in enumerate(ach+boards):
 hue=['#ef805f','#e5bd67','#72d1ca','#98bde9','#c5a4df'][i%5]
 emblem=['<path d="M140 200h232v150H140z M140 200l116 90 116-90"/>','<path d="M256 120l35 80 87 10-65 60 20 88-77-44-77 44 20-88-65-60 87-10z"/>','<circle cx="256" cy="245" r="106"/><circle cx="256" cy="245" r="63"/><circle cx="256" cy="245" r="17"/>','<path d="M170 140v210h200 M150 310l25 60h195l25-30 M200 175h140v110H200z"/>'][i%4]
 svg=f'<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512"><rect width="512" height="512" rx="100" fill="#122b45"/><circle cx="256" cy="238" r="191" fill="{hue}"/><circle cx="256" cy="238" r="174" fill="#1e4561"/><g fill="none" stroke="{hue}" stroke-width="18" stroke-linejoin="round">{emblem}</g><rect x="146" y="405" width="220" height="72" rx="22" fill="{hue}"/><text x="256" y="455" text-anchor="middle" font-family="sans-serif" font-size="48" font-weight="bold" fill="#122b45">{i+1:02}</text></svg>'
 (R/'assets/badges'/f"{a['id']}.svg").write_text(svg)
# Original gentle celesta/soft bass loops. Seven distinct harmonic/melodic variations.
rate=22050
for track in range(7):
 duration=16; samples=[];root=[196,220,174.614,207.65,185,164.81,246.94][track]
 scale=[1,1.25,1.5,2,1.5,1.25,1.125,1.5]
 for k in range(rate*duration):
  t=k/rate;beat=int(t*2);local=(t*2)%1;freq=root*scale[(beat+track)%len(scale)]
  melody=(math.sin(math.tau*freq*t)+.25*math.sin(math.tau*freq*2.01*t))*math.exp(-local*5)*.15
  bass=math.sin(math.tau*root*.5*t)*(.5-.5*math.cos(math.tau*(t%4)/4))*.07
  fade=min(1,t/.05,(duration-t)/.08);samples.append(int(max(-1,min(1,(melody+bass)*fade))*32767))
 with wave.open(str(R/'assets/audio'/f'music-{track}.wav'),'wb') as f:f.setnchannels(1);f.setsampwidth(2);f.setframerate(rate);f.writeframes(struct.pack('<'+'h'*len(samples),*samples))
(R/'assets/brand/app-icon.svg').write_text('<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512"><rect width="512" height="512" rx="112" fill="#143550"/><circle cx="256" cy="240" r="200" fill="#79d6dd"/><path d="M100 340l30 54h265l32-40" fill="none" stroke="#f3c56e" stroke-width="25"/><rect x="130" y="205" width="250" height="130" rx="25" fill="#eb7258"/><rect x="175" y="150" width="160" height="135" rx="12" fill="#fff0c9"/><path d="M175 205h160 M255 150v135" stroke="#eb7258" stroke-width="22"/><path d="M245 150q-80-100-80-25t80 25q80-100 80-25t-80 25" fill="none" stroke="#eb7258" stroke-width="18"/></svg>')
print('36 routes,20 achievements,3 boards,23 vector badges,7 original music loops generated.')

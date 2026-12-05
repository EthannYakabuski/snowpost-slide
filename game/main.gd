extends Node2D
const Model=preload("res://game/model.gd")
const Profile=preload("res://game/profile.gd")
const INK=Color("14334c")
const CREAM=Color("fff1d1")
const CORAL=Color("ed805e")
const MINT=Color("83dcd5")
var model=Model.new()
var profile=Profile.new()
var levels:Array=[]
var catalog:Dictionary={}
var screen="home"
var mode="campaign"
var stage=1
var run_id=""
var paid=false
var award={}
var page=0
var buttons:Array=[]
var dragging=false
var pointer=-1
var drag_start=Vector2.ZERO
var drag_end=Vector2.ZERO
var font:Font
var title_font:Font
var splash:Texture2D
var star:Texture2D
var empty_star:Texture2D
var button_tex:Texture2D
var tiles:Array=[]
var badges={}
var clock=0.0
var toast=""
var toast_time=0.0
var trail=PackedVector2Array()
var particles:Array=[]
var pulse=0.0
var save_timer=0.0
var observation_timer=0.0
var music:AudioStreamPlayer
var sfx:AudioStreamPlayer
var sounds={}
var track=-1
var pending:Callable
var reward_waiting=false

func _ready() -> void:
	font=ThemeDB.fallback_font
	title_font=load("res://assets/ui/font.ttf")
	if ResourceLoader.exists("res://assets/brand/splash.png"): splash=load("res://assets/brand/splash.png")
	star=load("res://assets/ui/star.png");empty_star=load("res://assets/ui/star-empty.png");button_tex=load("res://assets/ui/button.png")
	for i in [6,18,30,78,79,81,83]:
		var f="res://assets/ski/tile_%04d.png"%i
		if ResourceLoader.exists(f): tiles.append(load(f))
	levels=JSON.parse_string(FileAccess.get_file_as_string("res://game/levels.json"))
	catalog=JSON.parse_string(FileAccess.get_file_as_string("res://game/catalog.json"))
	for a in catalog.achievements+catalog.leaderboards: badges[a.id]=load("res://assets/badges/"+a.id+".png")
	profile.load_save();profile.refresh_day(today())
	music=AudioStreamPlayer.new();add_child(music);music.volume_db=-19
	sfx=AudioStreamPlayer.new();add_child(sfx);sfx.volume_db=-10
	for name in ["click","catch","error","win"]:
		var f="res://assets/audio/"+name+".ogg"
		if ResourceLoader.exists(f):sounds[name]=load(f)
	Services.configure_catalog(catalog);Services.submit_metrics(profile.metrics())
	Services.service_notice.connect(say)
	Services.fullscreen_pending.connect(func(_kind): dragging=false;pointer=-1;music.stream_paused=true)
	Services.fullscreen_visibility_changed.connect(func(showing):
		if not showing and screen!="pause":music.stream_paused=not profile.data.music)
	Services.interstitial_finished.connect(func(_shown):
		if pending.is_valid():
			var f=pending;pending=Callable();f.call())
	Services.reward_finished.connect(func(earned):
		if not reward_waiting:return
		reward_waiting=false
		if earned and model.continue_round():
			paid=false;award={};show_screen("pause");persist();say("Two more parcels. Resume when ready.")
		else:say("No reward earned. Your progress is safe."))
	show_screen("home")
	print("SNOWPOST_READY version=0.1.0 platform=",OS.get_name())

func today() -> String: return Time.get_date_string_from_system(true)
func say(message:String) -> void:toast=message;toast_time=4
func sound(key:String) -> void:
	if profile.data.sound and sounds.has(key):sfx.stream=sounds[key];sfx.play()

func show_screen(value:String) -> void:
	screen=value;dragging=false;pointer=-1;buttons.clear()
	Services.set_menu_visible(value not in ["play","pause"])
	var next_track=int((stage-1)/6)+1 if value in ["play","pause"] else 0
	if next_track!=track:
		track=next_track
		music.stream=load("res://assets/audio/music-%d.wav"%track)
		if music.stream is AudioStreamWAV:
			music.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD;music.stream.loop_end=int(music.stream.get_length()*music.stream.mix_rate)
		if DisplayServer.get_name()!="headless":music.play()
	music.stream_paused=not profile.data.music or value=="pause" or Services.fullscreen_ad_active()
	queue_redraw()

func persist() -> void:
	if run_id!="":profile.data.active={"id":run_id,"mode":mode,"stage":stage,"paid":paid,"award":award,"model":model.snapshot()}
	if not profile.save():say(profile.last_error)
	Services.submit_metrics(profile.metrics())

func start_route(id:int,kind:String="campaign") -> void:
	stage=clampi(id,1,36);mode=kind;paid=false;award={}
	run_id=str(Time.get_unix_time_from_system())+"-"+str(randi())
	model.setup(levels[stage-1],profile.data.upgrades,kind=="endless")
	trail.clear();show_screen("play");persist()

func resume_saved() -> void:
	var a=profile.data.active
	if not a.has_all(["id","mode","stage","paid","award","model"]) or not a.model is Dictionary or not model.restore(a.model):
		profile.data.active={};profile.save();say("No saved route is available.");return
	run_id=str(a.id);mode=str(a.mode);stage=int(a.stage);paid=bool(a.paid);award=a.award
	show_screen("result" if model.status in ["won","lost"] else "pause")

func settle() -> void:
	if paid:return
	award=profile.settle(run_id,model,mode,stage,today());paid=true
	Services.record_round_completed(run_id);persist()

func leave(callback:Callable) -> void:
	if pending.is_valid() or Services.fullscreen_ad_active():return
	settle();run_id="";profile.data.active={};profile.save()
	pending=callback
	Services.request_interstitial_at_transition()

func _notification(what:int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		if screen=="play":show_screen("pause");persist()
		if is_instance_valid(music):music.stream_paused=true
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN:
		if is_instance_valid(music) and screen!="pause" and not Services.fullscreen_ad_active():music.stream_paused=not profile.data.music
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST:
		if Services.fullscreen_ad_active():return
		if screen=="play":show_screen("pause");persist()
		elif screen=="result":leave(func():show_screen("home"))
		elif screen!="pause":show_screen("home")

func _process(delta:float) -> void:
	clock+=delta;toast_time=maxf(0,toast_time-delta);pulse=maxf(0,pulse-delta)
	if screen=="play" and not Services.fullscreen_ad_active():
		var old=model.status
		model.advance(delta)
		if model.status=="moving":
			trail.append(model.pos)
			while trail.size()>35:trail.remove_at(0)
		if model.event!="":
			if model.event=="delivery":
				sound("catch");pulse=1.5
				for i in 28:particles.append({"p":model.last_stop,"v":Vector2.from_angle(randf()*TAU)*randf_range(40,180),"life":1.2,"color":MINT if i%2==0 else CORAL})
			elif model.event=="miss":sound("error");say("Just outside. Adjust the next delivery.")
			elif model.event=="bank":sound("click")
			model.event=""
		if old=="moving" and model.status!="moving":
			persist()
			if model.status in ["won","lost"]:
				if model.status=="won":settle();sound("win")
				show_screen("result")
		save_timer+=delta
		if save_timer>1 and model.status=="moving":save_timer=0;persist()
	for i in range(particles.size()-1,-1,-1):
		particles[i].life-=delta;particles[i].p+=particles[i].v*delta
		if particles[i].life<=0:particles.remove_at(i)
	observation_timer+=delta
	if OS.is_debug_build() and OS.get_name()=="Android" and observation_timer>0.5:
		observation_timer=0
		var f=FileAccess.open("user://runtime-observation.json",FileAccess.WRITE)
		if f:f.store_string(JSON.stringify(observation()))
	queue_redraw()

func observation() -> Dictionary:
	return {"screen":screen,"mode":mode,"stage":stage,"model":model.snapshot(),"rank":profile.level(),"coins":profile.data.coins,"xp":profile.data.xp,"stars":profile.data.stars,"upgrades":profile.data.upgrades,"paid":paid,"award":award,"buttons":buttons.map(func(b):return {"text":b.text,"rect":[b.rect.position.x,b.rect.position.y,b.rect.size.x,b.rect.size.y]}),"viewport":[get_viewport_rect().size.x,get_viewport_rect().size.y],"services":Services.status()}

func layout_scale() -> float:return minf(get_viewport_rect().size.x/540.0,get_viewport_rect().size.y/960.0)
func offset() -> Vector2:return (get_viewport_rect().size-Vector2(540,960)*layout_scale())/2
func local_pointer(p:Vector2) -> Vector2:return (p-offset())/layout_scale()

func _input(e:InputEvent) -> void:
	if Services.fullscreen_ad_active() or pending.is_valid() or reward_waiting:return
	if e is InputEventScreenTouch:
		if e.pressed and pointer==-1:pointer=e.index;press(local_pointer(e.position))
		elif not e.pressed and pointer==e.index:release(local_pointer(e.position));pointer=-1
	elif e is InputEventScreenDrag and e.index==pointer:drag_end=local_pointer(e.position)
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.device!=-1:
		if e.pressed:press(local_pointer(e.position))
		else:release(local_pointer(e.position))
	elif e is InputEventMouseMotion and dragging and e.device!=-1:drag_end=local_pointer(e.position)
	elif e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
		if screen=="play":show_screen("pause");persist()

func press(p:Vector2) -> void:
	for b in buttons:
		if b.rect.has_point(p):sound("click");b.action.call();return
	if screen=="play" and model.status=="ready" and p.distance_to(Model.START)<65:
		dragging=true;drag_start=p;drag_end=p

func release(p:Vector2) -> void:
	if not dragging:return
	dragging=false
	if screen=="play" and model.launch(drag_start-p):trail.clear();sound("click");persist()

func label(text:String,p:Vector2,size:int=22,color:Color=CREAM,center:bool=false,heading:bool=false) -> void:
	var f=title_font if heading else font
	if center:p.x-=f.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2
	draw_string(f,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func panel(rect:Rect2,color:Color=INK) -> void:
	var box=StyleBoxFlat.new();box.bg_color=color;box.corner_radius_top_left=18;box.corner_radius_top_right=18;box.corner_radius_bottom_left=18;box.corner_radius_bottom_right=18
	draw_style_box(box,rect)

func button(text:String,rect:Rect2,action:Callable,primary:bool=false) -> void:
	panel(Rect2(rect.position+Vector2(0,5),rect.size),Color("0b2239"))
	panel(rect,CORAL if primary else Color("244e67"))
	draw_rect(Rect2(rect.position+Vector2(17,8),Vector2(4,rect.size.y-16)),Color("ffd598") if primary else MINT)
	label(text,rect.get_center()+Vector2(0,8),22,INK if primary else CREAM,true)
	buttons.append({"text":text,"rect":rect,"action":action})

func stars_at(center:Vector2,count:int,size:float=32) -> void:
	for i in 3:draw_texture_rect(star if i<count else empty_star,Rect2(center+Vector2((i-1)*size*1.2-size/2,-size/2),Vector2.ONE*size),false)

func _draw() -> void:
	if font==null:return
	buttons.clear()
	draw_rect(get_viewport_rect(),Color("0c2236"))
	draw_set_transform(offset(),0,Vector2.ONE*layout_scale())
	if splash!=null:draw_texture_rect(splash,Rect2(0,0,540,960),false)
	else:draw_rect(Rect2(0,0,540,960),Color("23556f"))
	if screen in ["play","pause","result"]:draw_pond()
	else:
		draw_rect(Rect2(0,0,540,960),Color(0.03,0.12,0.20,0.35))
		if screen!="home":panel(Rect2(18,85,504,735),Color(0.06,0.17,0.25,0.97))
	match screen:
		"home":draw_home()
		"map":draw_map()
		"workshop":draw_workshop()
		"journal":draw_journal()
		"settings":draw_settings()
		"daily":draw_daily()
		"play":draw_play()
		"pause":draw_pause()
		"result":draw_result()
	if toast_time>0:
		panel(Rect2(25,825,490,68),Color("15344d"))
		var message=toast
		if message.length()>49:
			label(message.substr(0,49),Vector2(40,851),16);label(message.substr(49,55),Vector2(40,875),16)
		else:label(message,Vector2(270,865),18,CREAM,true)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func draw_home() -> void:
	label("SNOWPOST",Vector2(270,112),51,CREAM,true,true)
	label("SLIDE",Vector2(270,166),47,MINT,true,true)
	label("Send a little warmth across the ice.",Vector2(270,204),19,CREAM,true)
	panel(Rect2(35,337,470,72),Color(0.05,0.16,0.23,0.9))
	label("POSTAL RANK %d"%profile.level(),Vector2(58,367),19,MINT)
	label("%d stamps"%int(profile.data.coins),Vector2(58,393),20)
	label("ROUTE %02d / 36"%profile.unlocked(),Vector2(310,382),20)
	button("Continue saved route" if not profile.data.active.is_empty() else "Play route %02d"%profile.unlocked(),Rect2(45,435,450,67),resume_saved if not profile.data.active.is_empty() else func():start_route(profile.unlocked()),true)
	button("Winter routes",Rect2(45,522,216,57),func():page=int((profile.unlocked()-1)/6);show_screen("map"))
	button("Daily post",Rect2(279,522,216,57),func():show_screen("daily"))
	button("Sled workshop",Rect2(45,598,216,57),func():show_screen("workshop"))
	button("Postal journal",Rect2(279,598,216,57),func():page=0;show_screen("journal"))
	button("Endless shift",Rect2(45,674,450,57),func():start_route(19,"endless"))
	button("Settings",Rect2(150,750,240,48),func():show_screen("settings"))
	label("Pull back. Release. Deliver.",Vector2(270,850),18,CREAM,true)

func head(title:String) -> void:
	label(title,Vector2(270,142),31,CREAM,true,true)
	button("Home",Rect2(35,742,135,53),func():show_screen("home"))

func draw_map() -> void:
	head("WINTER ROUTES")
	label(levels[page*6].district,Vector2(270,187),24,MINT,true)
	for i in 6:
		var id=page*6+i+1;var col=i%2;var row=int(i/2);var r=Rect2(40+col*240,220+row*155,220,134)
		panel(r,Color("244e67"));label("%02d"%id,r.position+Vector2(18,34),27,CORAL)
		label(levels[id-1].name,r.position+Vector2(110,65),18,CREAM,true)
		stars_at(r.position+Vector2(110,101),int(profile.data.stars[id-1]) if id<=profile.data.stars.size() else 0,25)
		if id<=profile.unlocked():buttons.append({"text":"Route %d"%id,"rect":r,"action":func():start_route(id)})
		else:label("LOCKED",r.position+Vector2(175,32),12,Color("9db5bf"),true)
	if page>0:button("Previous",Rect2(185,742,145,53),func():page-=1)
	if page<5:button("Next",Rect2(345,742,150,53),func():page+=1)

func draw_workshop() -> void:
	head("SLED WORKSHOP");label("%d stamps"%int(profile.data.coins),Vector2(270,191),24,MINT,true)
	var names=["Welcoming docks","Spare parcels","Priority service"]
	var desc=["Delivery rings grow by 2 each rank.","One extra parcel every two ranks.","Earn 3 extra stamps per route win."]
	for i in 3:
		var y=225+i*160;panel(Rect2(38,y,464,143),Color("244e67"))
		label(names[i],Vector2(57,y+31),23);label(desc[i],Vector2(57,y+61),18,MINT)
		label("Rank %d / 6"%int(profile.data.upgrades[i]),Vector2(57,y+112),20)
		button("%d stamps"%profile.cost(i) if profile.data.upgrades[i]<6 else "Max rank",Rect2(290,y+80,190,46),func():
			if profile.buy(i):sound("catch");persist()
			else:say("Earn more stamps on your routes."),true)

func draw_journal() -> void:
	head("POSTAL JOURNAL")
	var all=catalog.achievements+catalog.leaderboards;var metrics=profile.metrics()
	for i in range(page*5,mini(page*5+5,all.size())):
		var a=all[i];var y=205+(i%5)*97
		draw_texture_rect(badges[a.id],Rect2(40,y,76,76),false)
		label(a.name,Vector2(128,y+24),21)
		label(a.description,Vector2(128,y+48),15,MINT)
		var value=int(metrics.get(a.metric,0))
		label("%d / %d"%[mini(value,int(a.threshold)),int(a.threshold)] if a.has("threshold") else str(value),Vector2(128,y+73),18,CORAL)
	if page>0:button("Previous",Rect2(185,742,145,53),func():page-=1)
	if page<4:button("Next",Rect2(345,742,150,53),func():page+=1)

func draw_daily() -> void:
	head("DAILY POST")
	label(today(),Vector2(270,194),21,MINT,true)
	label("A warm welcome",Vector2(270,252),27,CREAM,true)
	label("Seven days of little gifts.",Vector2(270,286),20,MINT,true)
	button("Collect daily gift" if profile.data.gift_date<today() else "Gift collected today",Rect2(65,315,410,60),func():
		var n=profile.gift(today());persist();say("%d stamps received."%n if n>0 else "Come back tomorrow."),true)
	label("Deliver 9 parcels today",Vector2(270,433),26,CREAM,true)
	label("%d / 9 delivered"%int(profile.data.quest_deliveries),Vector2(270,470),21,MINT,true)
	button("Collect 65 stamps",Rect2(65,495,410,57),func():
		if profile.quest():persist();say("65 stamps received.")
		else:say("Finish today's deliveries first; claim once."))
	button("Play today's route",Rect2(65,603,410,64),func():start_route(int(today().hash()%36)+1,"daily"),true)

func draw_settings() -> void:
	head("SETTINGS")
	for i in 3:
		var key=["music","sound","motion"][i];button(key.capitalize()+": "+("On" if profile.data[key] else "Off"),Rect2(65,205+i*72,410,54),func():profile.data[key]=not profile.data[key];persist();show_screen("settings"))
	button("Play Games sign in",Rect2(65,439,410,54),func():Services.request_sign_in())
	button("Cloud achievements",Rect2(65,510,410,54),func():Services.open_achievements())
	button("Cloud leaderboards",Rect2(65,581,410,54),func():Services.open_leaderboards("postal_stars"))
	button("Ad privacy options",Rect2(65,652,410,54),func():Services.privacy_options())

func draw_pond() -> void:
	draw_rect(Rect2(0,0,540,960),Color(0.04,0.13,0.22,0.58))
	var chapter=clampi(int((stage-1)/6),0,5)
	var ice=["8bd1dc","9ed9d4","a5cbdc","bacde5","a7b8dc","91c9cb"][chapter]
	panel(Rect2(30,180,480,610),Color("d1e9ed"));panel(Rect2(48,193,444,580),Color("397b95"));panel(Rect2(59,202,422,562),Color(ice))
	for i in 22:
		var x=75+int(i*89)%380;var y=215+int(i*73)%525
		draw_line(Vector2(x,y),Vector2(x+20+(i%4)*12,y-4),Color(0.91,1,1,0.35),2)
	for i in 12:
		var x=12 if i%2==0 else 500;var y=175+i*51
		if not tiles.is_empty():draw_texture_rect(tiles[0],Rect2(x,y,30,42),false)
	if model.route.is_empty():return
	for rock in model.route.rocks:
		var p=Vector2(rock[0],rock[1]);var r=float(rock[2]);draw_circle(p+Vector2(3,6),r+4,Color(0.08,0.22,0.3,0.25));draw_circle(p,r,Color("546b80"));draw_circle(p+Vector2(-3,-5),r*.83,Color("e2eef0"))
	var target=model.target();var radius=model.target_radius()
	draw_circle(target,radius+5,INK);draw_circle(target,radius,Color("ed8b68"));draw_circle(target,radius*.73,Color("ffe7b1"));draw_circle(target,radius*.49,Color("5bb9c9"));draw_circle(target,9,INK)
	label("DELIVER",target+Vector2(0,-radius-15),15,INK,true)
	if trail.size()>1 and profile.data.motion:draw_polyline(trail,Color(1,1,1,0.6),7,true)
	if model.status=="ready":
		draw_arc(Model.START,39+sin(clock*3)*3,0,TAU,40,Color(1,1,1,0.8),3,true)
		label("PULL",Model.START+Vector2(0,-50),16,INK,true)
	sled(model.pos)
	if dragging:
		var pull=(drag_start-drag_end).limit_length(175)
		draw_line(Model.START,Model.START+pull*1.5,INK,4,true)
		draw_circle(Model.START+pull*1.5,7,CORAL)
		draw_line(Model.START,drag_end,Color("ed805e"),3,true)
		var predicted=Model.START+pull.normalized()*pow(pull.length()*4,2)/(2*Model.FRICTION)
		if predicted.x>67 and predicted.x<473 and predicted.y>211 and predicted.y<755:
			draw_arc(predicted,18,0,TAU,36,Color(0.06,0.20,0.29,0.6),2,true)
		label("POWER %d%%"%int(pull.length()/175*100),Vector2(270,813),19,CREAM,true)
	for p in particles:
		if profile.data.motion:draw_circle(p.p,4,Color(p.color,p.life/1.2))
	if pulse>0:label("DELIVERED!",Vector2(270,480),33,INK,true,true)

func sled(p:Vector2) -> void:
	draw_circle(p+Vector2(0,10),22,Color(0.1,0.25,0.31,0.3))
	panel(Rect2(p-Vector2(21,18),Vector2(42,41)),CORAL)
	draw_line(p+Vector2(-24,-22),p+Vector2(-24,27),CREAM,4,true);draw_line(p+Vector2(24,-22),p+Vector2(24,27),CREAM,4,true)
	draw_rect(Rect2(p-Vector2(14,14),Vector2(28,28)),CREAM)
	draw_line(p+Vector2(0,-14),p+Vector2(0,14),CORAL,5);draw_line(p+Vector2(-14,0),p+Vector2(14,0),CORAL,5)

func draw_play() -> void:
	label("%02d  %s"%[stage,model.route.district],Vector2(30,49),22,CREAM)
	label("%d delivered"%model.deliveries+ (" / 3" if not model.endless else ""),Vector2(30,88),25,MINT)
	label("%d points"%model.score,Vector2(30,121),19)
	button("Pause",Rect2(390,61,120,54),func():show_screen("pause");persist())
	for i in model.shots:draw_circle(Vector2(44+i*25,157),8,CORAL)
	label("%d parcels left"%model.shots,Vector2(260,162),19)
	if not dragging:
		label("Pull the sled back, then release.",Vector2(270,824),22,CREAM,true)
		label("Stop inside the ring. Rails bounce.",Vector2(270,858),18,MINT,true)
	if model.status=="moving":label("A little warmth is on its way...",Vector2(270,897),18,CREAM,true)

func draw_pause() -> void:
	draw_rect(Rect2(0,0,540,960),Color(0.02,0.09,0.16,0.7));panel(Rect2(45,265,450,425))
	label("TAKE A BREATHER",Vector2(270,333),29,CREAM,true,true)
	label("Your delivery is saved.",Vector2(270,380),22,MINT,true)
	button("Resume delivery",Rect2(75,420,390,64),func():show_screen("play"),true)
	button("Home - keep route",Rect2(75,511,390,58),func():persist();show_screen("home"))
	button("Finish this route",Rect2(75,597,390,52),func():leave(func():show_screen("home")))

func draw_result() -> void:
	draw_rect(Rect2(0,0,540,960),Color(0.02,0.09,0.16,0.72));panel(Rect2(35,200,470,595))
	var won=model.status=="won"
	label("WARMTH DELIVERED" if won else "ONE MORE TRY?",Vector2(270,260),28,CREAM,true,true)
	stars_at(Vector2(270,320),model.stars(),50)
	label("%d parcels  /  %d points"%[model.deliveries,model.score],Vector2(270,389),24,MINT,true)
	label("%d bullseyes  -  %d bank bounces"%[model.perfect,model.banks],Vector2(270,429),19,CREAM,true)
	if paid:label("+%d stamps    +%d XP"%[int(award.get("coins",0)),int(award.get("xp",0))],Vector2(270,476),24,CORAL,true)
	else:label("Your deliveries will count when you finish.",Vector2(270,476),18,CREAM,true)
	if won and mode=="campaign" and stage<36:
		button("Next route",Rect2(65,520,410,63),func():leave(func():start_route(stage+1)),true)
	elif not won and not model.continued:
		button("Watch ad: 2 extra parcels",Rect2(65,520,410,63),func():
			reward_waiting=true
			if not Services.request_rewarded_continue():reward_waiting=false;say("No ad available. You can retry for free."),true)
	button("Retry route",Rect2(65,611,410,57),func():leave(func():start_route(stage,mode)))
	button("Home",Rect2(65,699,410,53),func():leave(func():show_screen("home")))

func _exit_tree() -> void:
	if is_instance_valid(music):music.stop();music.stream=null
	if is_instance_valid(sfx):sfx.stop();sfx.stream=null
	buttons.clear();sounds.clear();badges.clear();pending=Callable()

class_name SnowProfile
extends RefCounted
var path: String
var data: Dictionary
var last_error = ""

func _init(save_path: String = "user://snowpost-v1.json") -> void:
	path = save_path
	data = defaults()

static func defaults() -> Dictionary:
	return {"schema":1,"coins":60,"xp":0,"stars":[],"upgrades":[0,0,0],"metrics":{},"paid":[],"gift_date":"","gift_streak":0,"quest_date":"","quest_deliveries":0,"quest_claimed":false,"daily_dates":[],"music":true,"sound":true,"motion":true,"active":{}}

static func valid(d: Variant) -> bool:
	if not d is Dictionary or d.get("schema") != 1: return false
	for k in ["coins","xp","gift_streak","quest_deliveries"]:
		var n = d.get(k)
		if not (n is int or n is float) or not is_finite(float(n)) or n<0 or n>100000000 or floorf(n)!=n: return false
	for k in ["stars","upgrades","paid","daily_dates"]:
		if not d.get(k) is Array: return false
	if d.stars.size()>36 or d.upgrades.size()!=3 or d.paid.size()>128: return false
	for n in d.stars:
		if not (n is int or n is float) or n<0 or n>3 or floorf(n)!=n: return false
	for n in d.upgrades:
		if not (n is int or n is float) or n<0 or n>6 or floorf(n)!=n: return false
	for k in ["music","sound","motion","quest_claimed"]:
		if not d.get(k) is bool: return false
	for k in ["gift_date","quest_date"]:
		if not d.get(k) is String or d[k].length()>10: return false
	for k in ["metrics","active"]:
		if not d.get(k) is Dictionary: return false
	for n in d.metrics.values():
		if not (n is int or n is float) or not is_finite(float(n)) or n<0 or n>100000000 or floorf(n)!=n: return false
	for k in ["paid","daily_dates"]:
		for v in d[k]:
			if not v is String or v.length()>80: return false
	return true

func load_save() -> void:
	for candidate in [path,path+".bak"]:
		if FileAccess.file_exists(candidate):
			var d = JSON.parse_string(FileAccess.get_file_as_string(candidate))
			if valid(d): data=d; return
	data=defaults()

func save() -> bool:
	if not valid(data): last_error="Progress validation failed"; return false
	var f = FileAccess.open(path+".tmp",FileAccess.WRITE)
	if f==null: last_error="Progress could not be saved"; return false
	f.store_string(JSON.stringify(data)); f.flush(); f.close()
	var absolute=ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path) and valid(JSON.parse_string(FileAccess.get_file_as_string(path))): DirAccess.copy_absolute(absolute,absolute+".bak")
	var error=DirAccess.rename_absolute(absolute+".tmp",absolute)
	last_error="" if error==OK else "Progress could not be saved"
	return error==OK

func level() -> int:
	return 1+int(sqrt(float(data.xp)/80.0))

func unlocked() -> int:
	for i in data.stars.size():
		if data.stars[i]==0: return i+1
	return mini(36,data.stars.size()+1)

func metrics() -> Dictionary:
	var m=data.metrics.duplicate()
	m.xp=data.xp; m.level=level();m.total_stars=0;m.campaign=0;m.perfect_routes=0;m.upgrades=0;m.daily=data.daily_dates.size()
	for s in data.stars:
		m.total_stars+=int(s);m.campaign+=int(s>0);m.perfect_routes+=int(s==3)
	for u in data.upgrades: m.upgrades+=int(u)
	return m

func refresh_day(day: String) -> void:
	if day>str(data.quest_date): data.quest_date=day;data.quest_deliveries=0;data.quest_claimed=false

func gift(day: String) -> int:
	if day<=str(data.gift_date): return 0
	var prior=Time.get_unix_time_from_datetime_string(str(data.gift_date)+"T00:00:00") if data.gift_date!="" else 0
	var now=Time.get_unix_time_from_datetime_string(day+"T00:00:00")
	data.gift_streak=int(data.gift_streak)%7+1 if now-prior==86400 else 1
	data.gift_date=day
	var award=20+int(data.gift_streak)*5
	data.coins+=award
	return award

func quest() -> bool:
	if data.quest_deliveries<9 or data.quest_claimed: return false
	data.quest_claimed=true;data.coins+=65;return true

func cost(index: int) -> int: return 100+int(data.upgrades[index])*110

func buy(index: int) -> bool:
	if index<0 or index>2 or data.upgrades[index]>=6 or data.coins<cost(index): return false
	data.coins-=cost(index);data.upgrades[index]+=1;return true

func settle(id: String, model: SnowModel, mode: String, stage: int, day: String) -> Dictionary:
	if data.paid.has(id): return {}
	data.paid.append(id)
	while data.paid.size()>128: data.paid.pop_front()
	var won=model.status=="won"
	var coins=model.deliveries*8+(25 if won else 0)+int(data.upgrades[2])*(3 if won else 0)
	var xp=model.deliveries*12+(20 if won else 0)
	data.coins+=coins;data.xp+=xp
	refresh_day(day);data.quest_deliveries+=model.deliveries
	for pair in [["rounds",1],["deliveries",model.deliveries],["shots",model.used],["banks",model.banks],["bullseyes",model.perfect],["wins",int(won)]]:
		data.metrics[pair[0]]=int(data.metrics.get(pair[0],0))+pair[1]
	data.metrics.best_score=maxi(int(data.metrics.get("best_score",0)),model.score)
	if won and mode=="campaign":
		while data.stars.size()<stage: data.stars.append(0)
		data.stars[stage-1]=maxi(int(data.stars[stage-1]),model.stars())
	if won and mode=="daily" and not data.daily_dates.has(day): data.daily_dates.append(day)
	if mode=="endless": data.metrics.endless_best=maxi(int(data.metrics.get("endless_best",0)),model.score)
	return {"coins":coins,"xp":xp}

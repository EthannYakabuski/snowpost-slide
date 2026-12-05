extends SceneTree
const Model=preload("res://game/model.gd")
const Profile=preload("res://game/profile.gd")
var checks=0
var failures:Array=[]
func check(value:bool,message:String) -> void:
	checks+=1
	if not value:failures.append(message);push_error(message)
func run_shot(m:SnowModel,pull:Vector2) -> void:
	check(m.launch(pull),"shot accepted")
	for i in 1500:
		m.advance(1.0/60.0)
		if m.status!="moving":break
	check(m.status!="moving","shot bounded")
func _initialize() -> void:call_deferred("run")
func run() -> void:
	var levels=JSON.parse_string(FileAccess.get_file_as_string("res://game/levels.json"))
	var results=[]
	for route in levels:
		var m=Model.new();m.setup(route)
		check(not m.launch(Vector2.ZERO),"tap rejected")
		for pull in route.solution_pulls:run_shot(m,Vector2(pull[0],pull[1]))
		check(m.status=="won" and m.deliveries==3 and m.stars()==3,"route %d baseline solution"%int(route.id))
		results.append({"route":route.id,"status":m.status,"stars":m.stars(),"score":m.score})
	var m=Model.new();m.setup(levels[0]);m.launch(Vector2(12,-90));m.advance(.1)
	var restored=Model.new();check(restored.restore(m.snapshot()),"active restore")
	for i in 600:m.advance(1.0/60);restored.advance(1.0/60)
	check(m.snapshot()==restored.snapshot(),"deterministic restart trajectory")
	var bad=m.snapshot();bad.velocity=[NAN,0];check(not Model.new().restore(bad),"nonfinite snapshot rejected")
	var collision=Model.new();collision.setup(levels[0]);run_shot(collision,Vector2(170,-5));check(collision.banks>0,"rail collision runtime")
	var loss=Model.new();loss.setup(levels[0])
	for i in 5:run_shot(loss,Vector2(0,20))
	check(loss.status=="lost","exhausted parcels lose")
	check(loss.continue_round() and loss.shots==2,"one continuation")
	loss.status="lost";check(not loss.continue_round(),"second continuation rejected")
	var p=Profile.new("user://qa-snowpost-test.json")
	check(p.gift("2026-12-05")==25,"first daily gift")
	check(p.gift("2026-12-05")==0 and p.gift("2026-12-04")==0,"daily replay/rollback rejected")
	check(p.gift("2026-12-06")==30,"gift streak")
	var before=p.data.coins
	check(not p.buy(-1) and not p.buy(3),"invalid upgrade rejected")
	check(p.data.coins==before,"invalid purchase preserves wallet")
	var win=Model.new();win.setup(levels[0])
	for pull in levels[0].solution_pulls:run_shot(win,Vector2(pull[0],pull[1]))
	check(not p.settle("unique",win,"campaign",1,"2026-12-05").is_empty(),"settlement")
	before=p.data.coins
	check(p.settle("unique",win,"campaign",1,"2026-12-05").is_empty() and p.data.coins==before,"exactly once payout")
	check(p.unlocked()==2 and p.metrics().campaign==1,"progress unlock")
	p.data.active={"model":win.snapshot()};check(p.save(),"save write")
	var q=Profile.new(p.path);q.load_save();check(q.data==JSON.parse_string(JSON.stringify(p.data)),"restart profile including active state")
	q.data.coins=-1;check(not Profile.valid(q.data),"negative wallet rejected")
	p.data.quest_deliveries=9;check(p.quest() and not p.quest(),"quest once")
	var catalog=JSON.parse_string(FileAccess.get_file_as_string("res://game/catalog.json"))
	check(catalog.achievements.size()==20 and catalog.leaderboards.size()==3,"catalog count")
	var f=FileAccess.open("res://build/model-tests.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"checks":checks,"failures":failures,"routes":results},"  "));f.close()
	print("SNOWPOST_TESTS checks=",checks," failures=",failures.size())
	quit(0 if failures.is_empty() else 1)

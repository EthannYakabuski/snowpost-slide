extends SceneTree
var failures=[]
var checks=0
func check(v:bool,s:String) -> void:
	checks+=1
	if not v:failures.append(s);push_error(s)
func _initialize() -> void:call_deferred("run")
func run() -> void:
	var game=load("res://scenes/main.tscn").instantiate()
	game.profile=SnowProfile.new("user://qa-snowpost-ui.json")
	root.add_child(game)
	await process_frame
	game.profile.data=SnowProfile.defaults()
	game.start_route(1)
	game.press(SnowModel.START+Vector2(25,0));game.release(SnowModel.START+Vector2(25,0))
	check(game.model.used==0,"off-center tap cannot consume a parcel")
	var down=InputEventScreenTouch.new();down.index=0;down.pressed=true;down.position=game.offset()+SnowModel.START*game.layout_scale()
	game._input(down)
	check(game.dragging,"native touch press begins aiming")
	var up=InputEventScreenTouch.new();up.index=0;up.pressed=false;up.position=game.offset()+(SnowModel.START-Vector2(0,-98))*game.layout_scale()
	game._input(up)
	check(game.model.status=="moving" and game.model.used==1,"native touch release launches once")
	game._input(up);check(game.model.used==1,"duplicate release cannot launch twice")
	game.show_screen("pause")
	var state=game.model.snapshot()
	game._process(.1);check(game.model.snapshot()==state,"pause freezes movement")
	game.persist()
	game.show_screen("home");game.resume_saved()
	check(game.screen=="pause" and game.model.used==1,"resume requires explicit action")
	game.model.status="lost";game.show_screen("result");game.reward_waiting=true
	root.get_node("Services").reward_finished.emit(false)
	check(game.model.status=="lost" and not game.model.continued,"unearned fixture cannot revive")
	game.reward_waiting=true;root.get_node("Services").reward_finished.emit(true)
	check(game.screen=="pause" and game.model.shots==2,"earned fixture restores two shots only after final callback")
	game.reward_waiting=true;root.get_node("Services").reward_finished.emit(true)
	check(game.model.shots==2,"duplicate earned fixture cannot add more shots")
	var f=FileAccess.open("res://build/ui-tests.json",FileAccess.WRITE);f.store_string(JSON.stringify({"checks":checks,"failures":failures,"scope":"Godot input/lifecycle fixtures; not real device gestures or native SDK proof"},"  "));f.close()
	down=null;up=null
	game.free()
	# AudioStreamPlayer.stop() releases its Ogg playback on the audio mixing thread.
	# Let that bounded teardown complete before ending the headless fixture process.
	await create_timer(0.25).timeout
	print("UI_CHECKS ",checks," failures=",failures.size())
	quit(0 if failures.is_empty() else 1)

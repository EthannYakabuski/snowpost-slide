class_name SnowModel
extends RefCounted

const START = Vector2(270, 715)
const FRICTION = 210.0
const DT = 1.0 / 120.0
var route: Dictionary = {}
var pos = START
var velocity = Vector2.ZERO
var status = "ready"
var deliveries = 0
var shots = 5
var used = 0
var score = 0
var banks = 0
var perfect = 0
var continued = false
var endless = false
var radius_bonus = 0
var extra_shots = 0
var event = ""
var last_stop = START
var shot_banks = 0
var accum = 0.0

func setup(definition: Dictionary, upgrades: Array = [0,0,0], infinite: bool = false) -> void:
	route = definition.duplicate(true)
	pos = START
	velocity = Vector2.ZERO
	status = "ready"
	deliveries = 0
	shots = 5 + int(upgrades[1]) / 2
	if infinite: shots = 3
	used = 0
	score = 0
	banks = 0
	perfect = 0
	continued = false
	endless = infinite
	radius_bonus = int(upgrades[0]) * 2
	extra_shots = int(upgrades[1]) / 2
	shot_banks = 0
	accum = 0
	event = ""

func target() -> Vector2:
	var p = route.targets[deliveries % route.targets.size()]
	return Vector2(float(p[0]),float(p[1]))

func target_radius() -> float:
	return float(route.radius) + radius_bonus

func launch(pull: Vector2) -> bool:
	if status != "ready" or shots <= 0 or pull.length() < 12 or not pull.is_finite(): return false
	velocity = pull.limit_length(175) * 4.0
	shots -= 1
	used += 1
	shot_banks = 0
	status = "moving"
	event = "launch"
	return true

func advance(delta: float) -> void:
	if status != "moving": return
	accum += minf(delta, 0.1)
	while accum >= DT and status == "moving":
		accum -= DT
		step()

func step() -> void:
	pos += velocity * DT
	for axis in [0,1]:
		var lo = 67.0 if axis == 0 else 211.0
		var hi = 473.0 if axis == 0 else 755.0
		if pos[axis] < lo:
			pos[axis] = lo + (lo-pos[axis]); velocity[axis] = absf(velocity[axis]) * 0.88; hit()
		elif pos[axis] > hi:
			pos[axis] = hi - (pos[axis]-hi); velocity[axis] = -absf(velocity[axis]) * 0.88; hit()
	for rock in route.rocks:
		var center = Vector2(float(rock[0]),float(rock[1]))
		var displacement = pos-center
		var reach = float(rock[2]) + 17.0
		if displacement.length() < reach:
			var normal = displacement.normalized() if displacement.length() > 0.01 else Vector2.UP
			pos = center+normal*reach
			if velocity.dot(normal)<0: velocity = velocity.bounce(normal)*0.72; hit()
	velocity = velocity.move_toward(Vector2.ZERO, FRICTION*DT)
	if velocity.length()<3.0: stop()

func hit() -> void:
	shot_banks += 1
	banks += 1
	event = "bank"

func stop() -> void:
	velocity = Vector2.ZERO
	last_stop = pos
	var distance = pos.distance_to(target())
	if distance <= target_radius():
		deliveries += 1
		var bullseye = distance <= 15
		perfect += int(bullseye)
		score += 100 + (50 if bullseye else 0) + mini(shot_banks,3)*25
		event = "delivery"
		if endless: shots += 1
		if not endless and deliveries >= route.targets.size():
			status = "won"
			return
	else: event = "miss"
	pos = START
	status = "ready" if shots > 0 else "lost"

func stars() -> int:
	if status != "won": return 0
	return 3 if used <= 3 else (2 if used <= 4 else 1)

func continue_round() -> bool:
	if status != "lost" or continued: return false
	continued = true
	shots = 2
	pos = START
	status = "ready"
	return true

func snapshot() -> Dictionary:
	return {"route":route,"pos":[pos.x,pos.y],"velocity":[velocity.x,velocity.y],"status":status,"deliveries":deliveries,"shots":shots,"used":used,"score":score,"banks":banks,"perfect":perfect,"continued":continued,"endless":endless,"radius_bonus":radius_bonus,"extra_shots":extra_shots}

func restore(d: Dictionary) -> bool:
	if not d.has_all(["route","pos","velocity","status","deliveries","shots","used","score","banks","perfect","continued","endless","radius_bonus","extra_shots"]): return false
	if not d.route is Dictionary or not d.route.has_all(["targets","rocks","radius"]): return false
	if not d.route.targets is Array or d.route.targets.is_empty() or d.route.targets.size()>3: return false
	for points in [d.route.targets, d.route.rocks]:
		if not points is Array: return false
		for p in points:
			if not p is Array or p.size()<2: return false
			for n in p:
				if not (n is int or n is float) or not is_finite(float(n)): return false
	for key in ["deliveries","shots","used","score","banks","perfect","radius_bonus","extra_shots"]:
		if not (d[key] is int or d[key] is float) or not is_finite(float(d[key])) or d[key]<0 or d[key]>10000000 or floorf(d[key])!=d[key]: return false
	for key in ["pos","velocity"]:
		if not d[key] is Array or d[key].size()!=2: return false
		for n in d[key]:
			if not (n is float or n is int) or not is_finite(float(n)) or absf(n)>10000: return false
	if d.status not in ["ready","moving","won","lost"] or not d.continued is bool or not d.endless is bool: return false
	if not (d.route.radius is int or d.route.radius is float) or d.route.radius<10 or d.route.radius>100: return false
	route = d.route.duplicate(true)
	pos = Vector2(d.pos[0],d.pos[1]); velocity = Vector2(d.velocity[0],d.velocity[1])
	for key in ["status","deliveries","shots","used","score","banks","perfect","continued","endless","radius_bonus","extra_shots"]: set(key,d[key])
	accum = 0
	return true

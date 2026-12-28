extends RefCounted
## Seeded, fixed-step island ecology. Coordinates are (x, z) in metres.
## Rebirth and karma are simulation rules, not claims about consciousness.

signal sampled

const STEP := 0.1
const FIRE_RADIUS := 2.4
const SHRINE := Vector2(0, -8)
const ACTIONS := ["forage", "rest", "explore", "flee", "share"]
const ROOTS := ["Aru", "Ila", "Kir", "Rav", "Nir", "Uma", "Dev", "Ama", "Vas", "Tar"]
const ENDS := ["na", "vi", "ja", "ka", "in", "ti", "ya", "shi", "nu", "la"]

const Trial = preload("res://sim/trial.gd")
const Disasters = preload("res://sim/disasters.gd")
const Avatar = preload("res://sim/avatar.gd")
var trial := Trial.new()
var avatar := Avatar.new()
var disasters := Disasters.new()
const Minds = preload("res://sim/minds.gd")
const Civilization = preload("res://sim/civilization.gd")
const Geology = preload("res://sim/geology.gd")
const Gifts = preload("res://sim/gifts.gd")
var minds := Minds.new()
var civilization := Civilization.new()
var geology := Geology.new()
var gifts := Gifts.new()
var forecast = preload("res://sim/forecast.gd").new()
var lineage = preload("res://sim/lineage.gd").new()
var ecology = preload("res://sim/ecology.gd").new()
var society = preload("res://sim/society.gd").new()
var tradition = preload("res://sim/tradition.gd").new()
var agents: Array = []
var trees: Array[Vector2] = []
var fruit: Array[int] = []
var hazards: Array[Vector2] = []
var fires: Array[Vector2] = []
var _burned := {} # Tree position to ignition tick, kept through the wet season.
var events: Array[String] = []
var flooding := false
var elapsed := 0.0
var rebirths := 0
# Experimental controls survive setup so repeated runs use the same treatment.
var research_seed := 108
var recall_sites := false
var allow_sharing := true
var shares := 0
var recalled_births := 0
var deaths: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _carry := 0.0
var _ticks := 0

func setup(seed_value: int) -> void:
	trial = Trial.new()
	avatar = Avatar.new()
	disasters = Disasters.new()
	minds = Minds.new()
	civilization = Civilization.new()
	geology = Geology.new()
	gifts = Gifts.new()
	research_seed = seed_value
	_rng.seed = seed_value
	agents.clear()
	events.clear()
	trees.clear()
	fruit.clear()
	fires.clear()
	_burned.clear()
	hazards.assign([Vector2(18, 12), Vector2(-21, 5), Vector2(4, -30)])
	_ticks = 0
	elapsed = 0.0
	_carry = 0.0
	rebirths = 0
	shares = 0
	recalled_births = 0
	deaths = {"age": 0, "hunger": 0, "fire": 0, "flood": 0, "war": 0}
	flooding = false
	while trees.size() < 16:
		var site := _point()
		if _danger(site) < 7 or site.length() > 43 or site.distance_to(SHRINE) < 15:
			continue
		var free := true
		for tree in trees:
			if site.distance_to(tree) < 10:
				free = false
		if free:
			trees.append(site)
			fruit.append(8)
	for i in 100:
		agents.append(_birth(i))
	society.setup(self)
	ecology.setup(self, seed_value)
	tradition.setup(self)
	lineage.setup(self)
	forecast.setup(self)
	minds.setup(self)
	civilization.setup(self)
	_log("100 lives begin on the island.")

func _point() -> Vector2:
	while true:
		var p := Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * 47.0
		if p.distance_to(SHRINE) > 10:
			return p
	return Vector2.ZERO

func _birth(i: int, prior: Dictionary = {}) -> Dictionary:
	var pos := _point()
	while _danger(pos) < 5.0 or pos.distance_to(_nearest_fire(pos)) < 5.0:
		pos = _point()
	var generosity := _rng.randf()
	var boldness := _rng.randf()
	if not prior.is_empty():
		generosity = lerpf(prior.generosity, generosity, 0.08)
		boldness = lerpf(prior.boldness, boldness, 0.08)
	return {
		"id": i, "name": ROOTS[floori(i * 0.1)] + ENDS[i % 10], "life": prior.get("life", 0) + 1,
		"karma": prior.get("karma", 0), "generosity": generosity, "boldness": boldness,
		"memory": [], "thought": "", "action": "explore", "pos": pos,
		"hp": 1.0, "age": 0.0, "lifespan": _rng.randf_range(120, 260),
		"hunger": _rng.randf_range(0.05, 0.75), "food": 0, "seed": false, "known": [],
		"target": _point(), "facing": Vector2.DOWN, "next": 0.0, "until": 0.0,
		"recipient": -1, "inside": false, "hot": false
	}

func configure(policy: String, shift_second := 0, intervene := false, recall := "none", duration := 60) -> void:
	assert(_ticks==0 and not trial.enabled)
	recall_sites = recall!="none"
	trial.configure(policy,shift_second,intervene,recall,duration)

func results() -> Dictionary:
	return trial.results()

func advance(delta: float) -> void:
	if delta <= 0 or not is_finite(delta):
		return
	_carry += delta
	while _carry + 1e-8 >= STEP:
		_carry -= STEP
		if trial.enabled and _ticks%10==0: trial.begin_second(self)
		_ticks += 1
		elapsed = _ticks * STEP
		var surge := (_ticks + (80 if trial.shifted else 0)) % 400 >= 320
		if surge != flooding:
			flooding = surge
			_log("Water surges in the pools." if flooding else "The flood subsides.")
		_update_fires()
		if disasters.enabled: disasters.advance(self)
		if geology.enabled: geology.tick(self)
		ecology.step(self)
		if _ticks % 20 == 0:
			for j in fruit.size():
				if trees[j] not in _burned:
					fruit[j] = mini(4 if trial.shifted else 8, fruit[j] + 1)
		for a in agents:
			_live(a)
		if _ticks % 10 == 0:
			society.tick(self)
			tradition.tick(self)
			if minds.enabled: minds.tick(self)
			if civilization.enabled: civilization.tick(self)
			if gifts.enabled: gifts.tick(self)
			for a in agents:
				var record: Dictionary = lineage.records[lineage._key(a)]
				record.tale = a.tale
				if not a.get("teacher_key","").is_empty():
					record.teacher = a.teacher_key
			lineage.tick(self)
			forecast.tick(self)
			if trial.enabled: trial.end_second(self)
			sampled.emit()

func _update_fires() -> void:
	var phase := (_ticks + (80 if trial.shifted else 0)) % 400
	if phase == 0:
		_burned.clear()
	if flooding:
		if not fires.is_empty():
			fires.clear()
			_log("Floodwater extinguished the forest fire.")
		return
	while not fires.is_empty() and _ticks - _burned[fires[0]] >= 100:
		fires.pop_front()
	if phase < 150 or phase % 30 != 0:
		return
	var site := -1
	if phase == 150:
		site = (trial.stream(self,77) if trial.enabled else _rng).randi_range(0, trees.size() - 1)
		_log("A fruit tree caught fire.")
	else:
		var nearest := INF
		for fire in fires:
			for j in trees.size():
				var distance := trees[j].distance_squared_to(fire)
				if trees[j] not in _burned and distance < nearest:
					nearest = distance
					site = j
	if site >= 0 and trees[site] not in _burned:
		fires.append(trees[site])
		_burned[trees[site]] = _ticks
		fruit[site] = 0

func _nearest_fire(p: Vector2) -> Vector2:
	var nearest := Vector2.INF
	for fire in fires:
		if p.distance_squared_to(fire) < p.distance_squared_to(nearest):
			nearest = fire
	return nearest

func _nearest_pool(p: Vector2) -> Vector2:
	var closest := hazards[0]
	for h in hazards:
		if p.distance_squared_to(h) < p.distance_squared_to(closest):
			closest = h
	return closest

func _danger(p: Vector2) -> float:
	return p.distance_to(_nearest_pool(p))

func _recipient(a: Dictionary) -> int:
	var near := 100.0
	var best := -1
	var p: Vector2 = a.pos
	for other in agents:
		if other.id == a.id or other.hunger < 0.52:
			continue
		var d := p.distance_squared_to(other.pos)
		if d < near:
			best = other.id
			near = d
	return best

func _live(a: Dictionary) -> void:
	a.age += STEP
	a.hunger = minf(1, a.hunger + STEP * (0.009 if a.action == "rest" else 0.015))
	var p: Vector2 = a.pos
	var distance := _danger(p)
	var heat := p.distance_to(_nearest_fire(p))
	var hazard := disasters.damage_rate(p) if disasters.enabled and not trial.enabled else 0.
	var ground:float = geology.damage_rate(p) if geology.enabled else 0.
	if hazard>0.:
		a.hp -= hazard*STEP
	elif heat <= FIRE_RADIUS:
		if not a.hot:
			_remember(a, "Fire burned me near a fruit tree.")
			a.next = 0.0
			a.boldness *= 0.9
		a.hp -= STEP * 1.2
	elif distance < 4:
		if not a.inside:
			_remember(a, "The pool hurt me.")
			a.boldness *= 0.9
		a.hp -= STEP * (0.84 if flooding else 0.23)
	elif ground>0.:
		a.hp -= STEP * ground
	elif a.action == "rest" and a.hunger < 0.75:
		a.hp = minf(1, a.hp + STEP * 0.05)
	a.inside = distance < 4
	a.hot = heat <= FIRE_RADIUS
	if a.hunger >= 1:
		a.hp -= STEP * 0.065
	if a.age >= a.lifespan or a.hp <= 0 or a.get("war_wound",false):
		var cause := "age" if a.age >= a.lifespan else ("flood" if a.inside else "hunger")
		if a.hot and a.hp <= 0:
			cause = "fire"
		if ground>0. and a.hp<=0. and not a.hot and not a.inside:
			cause = geology.hazard_name(p)
		if hazard>0. and a.hp<=0.:
			cause = disasters.kind
			_remember(a,"I was caught in the %s."%cause)
		if a.get("war_wound",false):
			cause = "war"
		if gifts.enabled and gifts.raise_if_blessed(self,a,cause): return
		var child := _birth(a.id, a)
		society.born(child,a)
		tradition.born(child)
		lineage.rebirth(self,a,child,cause)
		if minds.enabled: minds.rebirth(self,a,child)
		if trial.enabled:
			trial.birth(self,a,child)
		elif recall_sites and not a.known.is_empty():
			child.known = a.known.duplicate()
			recalled_births += 1
		agents[a.id] = child
		rebirths += 1
		deaths[cause] = deaths.get(cause,0)+1
		_log("%s died of %s and began life %d." % [a.name, cause, child.life])
		return

	if a.food > 0 and a.hunger > 0.48:
		a.food -= 1
		a.hunger = maxf(0.0, a.hunger - 0.55)
		if trial.enabled: trial.meal(self,a)
	if disasters.enabled and disasters.evacuate(self,a):
		_move(a)
		return
	if minds.enabled and minds.act(self,a): return
	if trial.policy!="scripted":
		trial.act(self,a)
		return
	if not allow_sharing and a.action == "share":
		a.action = "explore"
		a.recipient = -1
		a.thought = ""
		a.until = 0.0
		a.next = 0.0
	if elapsed >= a.next:
		a.next = elapsed + _rng.randf_range(0.7, 1.4)
		_plan(a, distance)
	if a.get("migration_target") is Vector2 and distance > 5 and heat > 3.6 and a.hunger < .86:
		a.target = a.migration_target
		a.action = "migrate"
		_move(a)
		return
	elif a.action == "migrate":
		_plan(a,distance)
	if a.action == "rest":
		return
	if a.action == "share" and a.recipient >= 0:
		var friend: Dictionary = agents[a.recipient]
		a.target = friend.pos
		if a.food > 0 and p.distance_to(friend.pos) < 2.0 and friend.hunger >= 0.52:
			transfer(a,friend)
			a.recipient = -1
			a.next = 0.0
			return
	_move(a)

func transfer(a: Dictionary, friend: Dictionary) -> void:
	friend.hunger -= 0.5
	shares += 1
	a.food -= 1
	a.karma += 1
	a.generosity = minf(1.0, a.generosity + 0.025)
	_remember(a, "I shared food with %s." % friend.name)
	_remember(friend, "%s fed me." % a.name)
	_log("%s offered food to %s." % [a.name, friend.name])
	if trial.enabled: trial.meal(self,friend)

func _plan(a: Dictionary, distance: float) -> void:
	var p: Vector2 = a.pos
	var best := -1
	var cost := INF
	for j in trees.size():
		var d := p.distance_to(trees[j])
		if d < 10.0 + 6.0 * a.genes.perception and j not in a.known:
			a.known.append(j)
			if a.known.size() == 1:
				_remember(a, "I discovered a fruit tree.")
		if j in a.known and fruit[j] > 0 and d < cost:
			best = j
			cost = d
	var fire := _nearest_fire(p)
	if p.distance_to(fire) < 4.5:
		a.until = 0.0
		a.thought = ""
		a.action = "flee"
		var escape := fire.direction_to(p)
		a.target = (p + (Vector2.RIGHT if escape.is_zero_approx() else escape) * 8).limit_length(47.0)
		return
	if distance < 5.0 - a.boldness * 1.4 or a.hunger >= 0.92:
		a.until = 0.0
	if elapsed >= a.until:
		a.thought = ""
		if distance < 5.0 - a.boldness * 1.4:
			a.action = "flee"
		elif a.hunger >= 0.44:
			a.action = "forage"
		elif a.hp < 0.8:
			a.action = "rest"
		# Keep the RNG draw in both arms when no sharing opportunity exists.
		elif a.food > 0 and _rng.randf() < a.generosity and allow_sharing and _recipient(a) >= 0:
			a.action = "share"
		else:
			a.action = "explore"
	if a.action == "flee":
		var away := _nearest_pool(p).direction_to(p)
		a.target = (p + (Vector2.RIGHT if away.is_zero_approx() else away) * 8).limit_length(47.0)
		return
	if ecology.plan(self, a, cost):
		return
	if a.action == "share" and a.food > 0:
		a.recipient = _recipient(a)
		if a.recipient >= 0:
			return
	if a.action == "forage" and best >= 0 and a.food < 2:
		a.target = trees[best]
		if cost < 2.0:
			var count := mini(2 - a.food, fruit[best])
			fruit[best] -= count
			ecology.gather(self, a, count)
			a.target = _point()
		return
	if p.distance_to(a.target) < 2.0:
		a.target = _point()

func _move(a: Dictionary) -> void:
	var p: Vector2 = a.pos
	var direction := p.direction_to(a.target)
	# Slide around the sanctuary when the desired step would cross its base.
	var radial := SHRINE.direction_to(p)
	if p.distance_to(SHRINE) < 10 and radial.dot(direction) < 0:
		var tangent := radial.orthogonal()
		direction = tangent if tangent.dot(direction) >= 0 else -tangent
	if not direction.is_zero_approx():
		a.facing = direction
	var speed := 4.6 if a.action == "flee" else 2.2
	if geology.enabled: speed *= geology.speed_factor(p)
	if civilization.enabled: speed *= civilization.road_factor(p)
	a.pos = (p + direction * STEP * speed).limit_length(47.9)
	if trial.enabled: trial.travel(self,a,p)

func _log(message: String) -> void:
	events.push_front(message)
	if events.size() > 12:
		events.pop_back()

func _remember(a: Dictionary, what: String) -> void:
	lineage.capture(a,what)
	a.memory.push_front(what)
	if a.memory.size() > 4:
		a.memory.pop_back()

func observations() -> Array:
	var result := []
	for a in agents:
		var observation := {
			"id": a.id, "life": a.life, "name": a.name, "action": a.action,
			"hunger": snappedf(a.hunger, 0.01), "hp": snappedf(a.hp, 0.01),
			"food_in_hand": a.food, "has_seed": a.seed, "food_known": not a.known.is_empty(),
			"danger_distance": snappedf(_danger(a.pos), 0.1), "flooding": flooding,
			"fire_distance": null if fires.is_empty() else snappedf(a.pos.distance_to(_nearest_fire(a.pos)), 0.1),
			"hunger_nearby": _recipient(a) >= 0, "karma": a.karma,
			"generosity": snappedf(a.generosity, 0.01), "memory": a.memory.duplicate(),
			"stage":tradition.stage(a), "creation_story":tradition.story(a)
		}
		observation.merge(society.observation(a))
		result.append(observation)
	return result

func apply_decisions(items: Array) -> void:
	if trial.enabled: return
	for item in items:
		if not item is Dictionary or not item.get("id") is int:
			continue
		if item.id < 0 or item.id >= agents.size() or item.get("action") not in ACTIONS:
			continue
		if item.action == "share" and not allow_sharing:
			continue
		var a: Dictionary = agents[item.id]
		if item.get("life") != a.life or not item.get("thought") is String:
			continue
		if item.action == "explore" and a.action != "explore":
			a.target = _point()
		a.action = item.action
		a.thought = item.thought.left(180)
		a.next = 0.0
		a.until = elapsed + 10.0

extends RefCounted
## One tick per simulated second. Membership is a home affiliation. Temporary
## foraging trips do not change it. Migration requires arriving at a new camp.
## The invented dialects share roots and apply local sound changes in stages.

const CENTERS := [Vector2(-22,-20), Vector2(24,-18), Vector2(18,26), Vector2(-19,26)]
const NAMES := ["Amara", "Tirava", "Soma", "Vela"]
const COLORS := [Color("f7bc50"), Color("6fe0eb"), Color("f18390"), Color("a2dd68")]
const ROOTS := {"water":"sala", "fruit":"mara", "fire":"tavi", "peace":"sami"}
const CUSTOMS := ["Orchard keepers", "Wayfinders", "Seed sharers", "Rain singers"]
var regions: Array = []
var migrations := 0
var casualties := 0
var treaties := 0
var wars := 0
var _time := 0
var _combatants := []
var _truce := 0
var _end := 0

func setup(world) -> void:
	regions.clear()
	_combatants.clear()
	_time = 0
	_truce = 0
	migrations = 0
	casualties = 0
	treaties = 0
	wars = 0
	for i in CENTERS.size():
		regions.append({
			"name": NAMES[i], "center": CENTERS[i], "color": COLORS[i],
			"population": 0, "drought": false, "enemy": -1, "territory": 3.0,
			"discoveries": [], "established": false, "settlement_level": 0, "country": "",
			"language": "Sama", "words": ROOTS.duplicate(), "culture": "Foragers",
			"fruit": 0, "need": 0, "burning": false, "pressure": 0
		})
	for a in world.agents:
		born(a, {})
		regions[a.region].population += 1

func _nearest(p: Vector2) -> int:
	var nearest := 0
	for i in CENTERS.size():
		if p.distance_squared_to(CENTERS[i]) < p.distance_squared_to(CENTERS[nearest]):
			nearest = i
	return nearest

func _identify(a: Dictionary) -> void:
	var r: Dictionary = regions[a.region]
	a.language = r.language
	a.culture = r.culture
	a.country = r.country

func born(a: Dictionary, prior: Dictionary) -> void:
	# Birthplace shapes affiliation independently of prior-life experiences.
	if prior.get("war_wound", false):
		casualties += 1
	a.region = _nearest(a.pos)
	a.migration_target = null
	a.destination = -1
	a.war_wound = false
	a.settled = _time
	_identify(a)

func observation(a: Dictionary) -> Dictionary:
	var r: Dictionary = regions[a.region]
	return {"region": r.name, "language": a.language, "country": a.country,
		"culture": a.culture, "drought": r.drought, "at_war": r.enemy >= 0,
		"discoveries": r.discoveries.duplicate(), "words": r.words.duplicate(), "migrating": a.destination >= 0}

func tick(world) -> void:
	_time += 1
	for i in regions.size():
		var r: Dictionary = regions[i]
		r.population = 0
		r.fruit = 0
		r.need = 0
		r.burning = false
		var dry := (_time + 136 - i * 43) % 172 < 28
		if r.drought != dry:
			r.drought = dry
			world._log(("Drought in " if dry else "Rain returned to ") + r.name + ".")
	for p in world.fires:
		regions[_nearest(p)].burning = true
	for j in world.trees.size():
		var r: Dictionary = regions[_nearest(world.trees[j])]
		if r.drought:
			world.fruit[j] = maxi(0, world.fruit[j] - 1)
		r.fruit += world.fruit[j]
	for a in world.agents:
		_arrival(a, world)
		var r: Dictionary = regions[a.region]
		r.population += 1
		if a.hunger > 0.6:
			r.need += 1
	for i in regions.size():
		_settle(i, world)
	for a in world.agents:
		_identify(a)
		_travel(a, world)
	_politics(world)

func discover(world, a: Dictionary, skill: String) -> void:
	var r: Dictionary = regions[a.region]
	if skill not in r.discoveries:
		r.discoveries.append(skill)
		world._log("%s discovered %s in %s." % [a.name, skill.to_lower(), r.name])

func _settle(i: int, world) -> void:
	var r: Dictionary = regions[i]
	r.territory = move_toward(r.territory, clampf(8 + 0.5 * r.population, 4, 22), 0.36)
	var level: int = r.settlement_level + 1
	var skills := ["Gathering", "Sowing", "Agriculture"]
	if r.population < 5 or level > skills.size() or skills[level - 1] not in r.discoveries:
		return
	r.settlement_level = level
	r.established = true
	if level == 1:
		world._log("%s established a settlement." % r.name)
	elif level == 2:
		r.culture = CUSTOMS[i]
		r.language = ["Seme", "Simi", "Somo", "Sumu"][i]
		for key in r.words:
			r.words[key] = r.words[key].replace("a", ["e","i","o","u"][i])
		world._log("%s now speak %s." % [r.name, r.language])
	else:
		for key in r.words:
			r.words[key] = r.words[key].replace("s", ["sh","h","ch","z"][i])
		r.country = r.name + [" Union", " Republic", " League", " Council"][i]
		world._log("The %s formed." % r.country)

func _arrival(a: Dictionary, world) -> void:
	if a.destination < 0:
		return
	if a.pos.distance_to(a.migration_target) < 6.0:
		a.region = a.destination
		a.settled = _time
		migrations += 1
		var note := "I settled in %s." % regions[a.region].name
		world._remember(a, note)
		world._log("%s moved to %s." % [a.name, regions[a.region].name])
	elif _time < a.deadline:
		return
	a.migration_target = null
	a.destination = -1
	a.next = 0.0

func _travel(a: Dictionary, world) -> void:
	var r: Dictionary = regions[a.region]
	if a.destination >= 0 or not r.established:
		return
	# Local customs affect food generosity and willingness to range farther.
	if r.culture == "Seed sharers":
		a.generosity = minf(1, a.generosity + 0.001)
	var delay := 12 if r.culture == "Wayfinders" else 18
	if _time - a.settled < delay or (_time + a.id) % 19 != 0 or r.population < 8:
		return
	var cause := ""
	if r.drought:
		cause = "drought"
	elif r.burning:
		cause = "forest fire"
	elif a.hunger > 0.67:
		cause = "hunger"
	if cause.is_empty():
		return
	var best := -1
	var score := -INF
	for i in regions.size():
		var target: Dictionary = regions[i]
		if i == a.region or target.drought or target.burning or not target.established:
			continue
		var value: float = target.fruit - target.population * 0.8 - a.pos.distance_to(target.center) * 0.4
		if value > score:
			best = i
			score = value
	if best >= 0:
		a.migration_target = regions[best].center
		a.destination = best
		a.deadline = _time + 48
		world._remember(a, "I left %s due to %s." % [r.name, cause])

func _politics(world) -> void:
	# A single dispute can run for 12 seconds with at most two casualties.
	# Only nearby members of rival countries can encounter one another.
	if not _combatants.is_empty():
		var left: Dictionary = regions[_combatants[0]]
		var right: Dictionary = regions[_combatants[1]]
		if _time >= _end:
			left.enemy = -1
			right.enemy = -1
			_combatants.clear()
			treaties += 1
			_truce = _time + 20
			world._log("%s and %s made peace." % [left.name, right.name])
		elif _end - _time in [8, 4]:
			_encounter(world)
		return
	if _time < _truce:
		return
	for i in regions.size():
		var r: Dictionary = regions[i]
		if r.country.is_empty():
			continue
		var shortfall: bool = r.drought or r.need > r.fruit + 3
		r.pressure = clampi(r.pressure + (1 if shortfall else -1), 0, 12)
		if r.pressure < 10 or r.population < 5:
			continue
		for j in [(i + 1) % 4, (i + 3) % 4]:
			var neighbor: Dictionary = regions[j]
			if neighbor.country.is_empty() or neighbor.population < 5 or neighbor.fruit <= r.fruit:
				continue
			r.enemy = j
			neighbor.enemy = i
			r.pressure = 0
			_combatants = [i, j]
			_end = _time + 12
			wars += 1
			world._log("%s and %s entered a food war." % [r.name, neighbor.name])
			return

func _encounter(world) -> void:
	var distance := 8.0
	var victim := {}
	for a in world.agents:
		if a.region != _combatants[0]:
			continue
		for b in world.agents:
			if b.region != _combatants[1]:
				continue
			var d: float = a.pos.distance_to(b.pos)
			if d < distance:
				victim = a if a.hp <= b.hp else b
				distance = d
	if not victim.is_empty():
		victim.war_wound = true

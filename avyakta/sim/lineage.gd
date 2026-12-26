extends RefCounted
## The body belongs to a family. The observer follows an ID across bodies.
## Every family link names a specific incarnation so a newborn never takes
## over the former occupant's relationships. Records contain plain data.
var records := {}

func setup(world) -> void:
	records.clear()
	for a in world.agents:
		_register(a, world.elapsed)

func _key(a: Dictionary) -> String:
	return "%d:%d" % [a.id, a.life]

func _register(a: Dictionary, now: float) -> void:
	if not a.has("genes"):
		a.genes = {"vigor": (a.lifespan - 120.0) / 140.0,
			"perception": fposmod(a.lifespan * 37.0, 1.0)}
	a.parents = []
	a.children = []
	a.highlights = []
	a.bonds = {}
	a.next_birth = now
	var key := _key(a)
	records[key] = {"name": a.name, "life": a.life, "tale": a.get("tale",-1), "born": now - a.age,
		"genes": a.genes.duplicate(), "parents": [], "children": []}

# This archive is held by the observer. Rebirth leaves the agent's own
# short-term memory empty. Prefer turning points over repeated routine events.
func capture(a: Dictionary, what: String) -> void:
	if not a.has("highlights") or what in a.highlights:
		return
	var events: Array = a.highlights
	if events.size() >= 8:
		if what.begins_with("I shared") or what.ends_with("fed me."):
			return
		events.pop_back()
	events.push_front(what)

func tick(world) -> void:
	# Contact builds familiarity in both directions. A distant friendship
	# fades over time, and archived relationships do not transfer at birth.
	for a in world.agents:
		for key in a.bonds.keys():
			a.bonds[key] -= 1
			if a.bonds[key] <= 0:
				a.bonds.erase(key)
	for a in world.agents:
		for i in range(a.id + 1, world.agents.size()):
			var b: Dictionary = world.agents[i]
			if a.pos.distance_squared_to(b.pos) > 36.0:
				continue
			var level := mini(100, a.bonds.get(_key(b), 0) + 8)
			a.bonds[_key(b)] = level
			b.bonds[_key(a)] = level

func _family(a: Dictionary) -> Array:
	var family := [_key(a)]
	for parent in a.parents:
		family.append(parent)
		family.append_array(records[parent].parents)
	return family

func _related(a: Dictionary, b: Dictionary) -> bool:
	var family := _family(a)
	for relative in _family(b):
		if relative in family:
			return true
	return false

func _pair(world, lost: Dictionary) -> Array:
	var candidates := []
	for a in world.agents:
		if a.id == lost.id or a.hp < 0.5 or a.hunger > 0.8 or a.war_wound:
			continue
		if a.next_birth > world.elapsed or world.tradition.stage(a) != "Adult":
			continue
		if world._danger(a.pos) < 5.0 or a.pos.distance_to(world._nearest_fire(a.pos)) < 5.0:
			continue
		candidates.append(a)
	var pair := []
	var best := -INF
	for i in candidates.size():
		var a: Dictionary = candidates[i]
		for j in range(i + 1, candidates.size()):
			var b: Dictionary = candidates[j]
			var distance: float = a.pos.distance_to(b.pos)
			if distance > 12.0:
				continue
			var affinity: float = a.bonds.get(_key(b), 0) - distance
			if affinity > best and not _related(a, b):
				pair = [a, b]
				best = affinity
	return pair

func rebirth(world, a: Dictionary, child: Dictionary, cause: String) -> void:
	var departed := _key(a)
	for resident in world.agents:
		resident.bonds.erase(departed)
	for memory in a.memory:
		capture(a, memory)
	records[departed].merge({"died": world.elapsed, "cause": cause,
		"age": a.age, "memories": a.highlights.duplicate(),
		"karma": a.karma, "friend": _friend(a)})
	var pair := _pair(world, a)
	if pair.is_empty():
		# With no eligible couple a new founder keeps the world populated.
		_register(child, world.elapsed)
		return
	# Blend parental traits with small variation from the fresh body's seed.
	# Personality tendencies and sharing score follow the prior life separately.
	child.genes = {}
	for trait_name in ["vigor", "perception"]:
		var mid: float = (pair[0].genes[trait_name] + pair[1].genes[trait_name]) * 0.5
		var variation := fposmod(child.lifespan * (17 if trait_name == "vigor" else 31), 1.0)
		child.genes[trait_name] = clampf(mid + (variation - 0.5) * 0.1, 0, 1)
	child.lifespan = 120.0 + 140.0 * child.genes.vigor
	child.pos = pair[0].pos
	world.society.born(child, {})
	_register(child, world.elapsed)
	var key := _key(child)
	for parent in pair:
		var p := _key(parent)
		parent.next_birth = world.elapsed + 12.0
		parent.children.append(key)
		records[p].children.append(key)
		child.parents.append(p)
		records[key].parents.append(p)
		child.bonds[p] = 60
		parent.bonds[key] = 60
		world._remember(parent, "My child %s was born." % child.name)
	world._log("%s and %s welcomed %s." % [pair[0].name, pair[1].name, child.name])

func _label(key: String) -> String:
	return "%s·%d" % [records[key].name, records[key].life]

func _names(keys: Array) -> String:
	var result := []
	for key in keys.slice(0, 3):
		result.append(_label(key))
	if keys.size() > 3:
		result.append("+%d" % (keys.size() - 3))
	return ", ".join(result) if result else "none"

func _friend(a: Dictionary) -> String:
	var closest := ""
	for key in a.bonds:
		if key in a.parents or key in a.children:
			continue
		if closest.is_empty() or a.bonds[key] > a.bonds[closest]:
			closest = key
	return "none" if closest.is_empty() else _label(closest) + " (%d)" % a.bonds[closest]

func describe(a: Dictionary) -> String:
	var prior: Dictionary = records.get("%d:%d" % [a.id, a.life - 1], {})
	var past := "First life" if prior.is_empty() else "Last death · %s" % prior.cause
	return ("Age %.0fs  ·  Vigor %.0f%%  ·  Perception %.0f%%\nParents %s  ·  Children %s\nClosest %s  ·  %s"
		% [a.age, 100 * a.genes.vigor, 100 * a.genes.perception,
			_names(a.parents), _names(a.children), _friend(a), past])

# Index zero always means the most recent completed life.
func previous(a: Dictionary, index: int) -> String:
	if index < 0 or index >= a.life - 1:
		return "No earlier life recorded."
	var past: Dictionary = records["%d:%d" % [a.id, a.life - index - 1]]
	var memories := "  ".join(past.memories)
	return ("%s · life %d  ·  %.0fs  ·  died of %s  ·  karma %d\nParents %s  ·  Children %s\nClosest %s\n%s"
		% [past.name, past.life, past.age, past.cause, past.karma, _names(past.parents),
			_names(past.children), past.friend, memories if memories else "No memories recorded."])

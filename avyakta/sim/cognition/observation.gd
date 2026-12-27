extends RefCounted
## Only this boundary reads the simulator. Copy values, never agent dictionaries.
## The solid shrine occludes sight. A fruit estimate saturates at two units.
const SHRINE := Vector2(0, -8)
const WALL := 9.0

static func visible(p: Vector2, q: Vector2, radius: float) -> bool:
	if p.distance_squared_to(q) > radius * radius:
		return false
	if p == q:
		return true
	var closest := Geometry2D.get_closest_point_to_segment(SHRINE, p, q)
	return closest.distance_squared_to(SHRINE) >= WALL * WALL

static func _sample(obs: Dictionary, q: Vector2) -> Dictionary:
	return {"pos": q, "time": obs.time, "source": "observed",
		"confidence": 1.0 - 0.35 * q.distance_to(obs.pos) / obs.radius}

static func capture(w, a: Dictionary) -> Dictionary:
	var p: Vector2 = a.pos
	var radius := 10.0 + 6.0 * clampf(a.genes.perception, 0, 1)
	var obs := {"id": a.id, "life": a.life, "time": w.elapsed, "pos": p, "facing": a.facing,
		"hunger": a.hunger, "hp": a.hp, "food": a.food, "seed": a.seed,
		"sharing": w.allow_sharing, "radius": radius, "trees": [], "others": [],
		"plots": [], "deer": [], "dangers": []}
	for i in w.trees.size():
		if visible(p, w.trees[i], radius):
			var item := _sample(obs, w.trees[i])
			item.index = i
			item.stock = mini(w.fruit[i], 2)
			obs.trees.append(item)
	for q in w.hazards:
		if visible(p, q, radius):
			var pool := _sample(obs, q)
			pool.kind = "pool"
			pool.radius = 4.0
			obs.dangers.append(pool)
	for q in w.fires:
		if visible(p, q, radius):
			var fire := _sample(obs, q)
			fire.kind = "fire"
			fire.radius = 2.4
			obs.dangers.append(fire)
	for other in w.agents:
		if other.id != a.id and visible(p, other.pos, radius):
			var peer := _sample(obs, other.pos)
			peer.id = other.id
			peer.hungry = other.hunger >= 0.52
			obs.others.append(peer)
	for animal in w.ecology.animals:
		if animal.alive and visible(p, animal.pos, minf(radius, 10)):
			obs.deer.append(_sample(obs, animal.pos))
	for field in w.ecology.plots:
		if field.region == a.region and visible(p, field.pos, radius):
			var plot := _sample(obs, field.pos)
			plot.ripe = field.growth >= 1.0
			plot.planted = field.planted
			obs.plots.append(plot)
	return obs

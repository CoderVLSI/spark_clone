extends RefCounted
## Stable slots let a renderer reuse meshes across hunts and births.
## The ecology owns its own RNG so movement never consumes the agents' stream.
const CAPACITY := 24
const REFUGE := 4
var animals: Array = []
var plots: Array = []
var hunts := 0
var births := 0
var gathered := 0
var harvests := 0
var living := 0
var _rng := RandomNumberGenerator.new()

func setup(world, seed_value: int) -> void:
	_rng.seed = seed_value ^ 987113
	animals.clear()
	plots.clear()
	hunts = 0
	gathered = 0
	harvests = 0
	births = 0
	living = CAPACITY
	for i in CAPACITY:
		var p := Vector2.ZERO
		while not _habitat(world, p):
			p = Vector2.from_angle(TAU * _rng.randf()) * _rng.randf_range(12, 44)
		animals.append({"pos": p, "alive": true, "born_at": -30.0, "due": 0.0,
			"facing": Vector2.from_angle(TAU * _rng.randf()), "turn": 0.0, "alarm": 0.0})
	for i in world.society.regions.size():
		var center: Vector2 = world.society.regions[i].center
		# Pick two clear sites on the outer ring of each settlement.
		for side in [-1, 1]:
			var best := -INF
			var site := center
			for j in 24:
				var point := center + Vector2.from_angle(TAU * j / 24) * 8.0
				if not _habitat(world, point):
					continue
				var gap := 10.0
				for tree in world.trees:
					gap = minf(gap, point.distance_to(tree))
				for plot in plots:
					gap = minf(gap, point.distance_to(plot.pos))
				var score: float = gap + side * (point.x - center.x) * 0.4
				if score > best:
					best = score
					site = point
			plots.append({"pos": site, "growth": 0.0, "planted": false, "region": i,
				"worker": -1, "lease": 0.0})

func _habitat(world, p: Vector2) -> bool:
	return p.length() < 46.5 and p.distance_to(world.SHRINE) > 11 and world._danger(p) > 5.5

func step(world) -> void:
	for deer in animals:
		if not deer.alive:
			if world.elapsed >= deer.due:
				_repopulate(world, deer)
			continue
		if world.elapsed >= deer.turn:
			deer.turn = world.elapsed + _rng.randf_range(1, 4)
			deer.facing = deer.facing.rotated(_rng.randf_range(-1.3, 1.3))
		var speed := 2.0 if deer.alarm > world.elapsed else 0.9
		var next: Vector2 = deer.pos + deer.facing * speed * world.STEP
		if _habitat(world, next) and next.distance_to(world._nearest_fire(next)) > 3:
			deer.pos = next
		else:
			deer.facing = deer.facing.rotated(2.0)
	for plot in plots:
		if not plot.planted:
			continue
		var dry: bool = world.society.regions[plot.region].drought
		var duration := 42.0 if dry else 14.0
		plot.growth = minf(1.0, plot.growth + world.STEP / duration)

func _repopulate(world, deer: Dictionary) -> void:
	deer.due = world.elapsed + 3
	var start := _rng.randi_range(0, animals.size() - 1)
	for j in animals.size():
		var parent: Dictionary = animals[(start + j) % animals.size()]
		if not parent.alive or world.elapsed - parent.born_at < 10:
			continue
		var site: Vector2 = parent.pos + Vector2.from_angle(_rng.randf() * TAU)
		if _habitat(world, site) and site.distance_to(world._nearest_fire(site)) > 3:
			deer.alive = true
			deer.pos = site
			deer.born_at = world.elapsed
			births += 1
			living += 1
			return

func gather(world, a: Dictionary, count: int) -> void:
	gathered += count
	a.food += count
	a.seed = true
	world.society.discover(world, a, "Gathering")

func _hunt(world, a: Dictionary, cost: float) -> bool:
	if living <= REFUGE or (a.boldness < 0.48 and a.hunger < 0.73):
		return false
	var closest := {}
	var distance := minf(10, cost)
	for deer in animals:
		if not deer.alive or world.elapsed - deer.born_at < 8:
			continue
		var d: float = a.pos.distance_to(deer.pos)
		if d < distance:
			distance = d
			closest = deer
	if closest.is_empty():
		return false
	world.society.discover(world, a, "Tracking")
	a.action = "hunt"
	a.target = closest.pos
	if distance <= 2.2:
		closest.alive = false
		closest.due = world.elapsed + _rng.randf_range(12, 23)
		hunts += 1
		living -= 1
		a.food = 2
		world.society.discover(world, a, "Hunting")
		world._remember(a, "I hunted a deer for food.")
	elif distance < 5:
		closest.facing = a.pos.direction_to(closest.pos)
		closest.alarm = world.elapsed + 1.5
	return true

func _farm(world, a: Dictionary) -> bool:
	var choice := {}
	var best := INF
	for i in range(2 * a.region, 2 * a.region + 2):
		var plot: Dictionary = plots[i]
		if plot.worker != a.id and plot.lease > world.elapsed:
			continue
		if plot.planted and (plot.growth < 1 or a.food >= 2):
			continue
		if not plot.planted and not a.seed:
			continue
		var d: float = a.pos.distance_to(plot.pos)
		if d < best:
			best = d
			choice = plot
	if choice.is_empty():
		return false
	choice.worker = a.id
	choice.lease = world.elapsed + 2
	a.action = "harvest" if choice.planted else "plant"
	a.target = choice.pos
	if best > 1.8:
		return true
	choice.lease = 0
	choice.growth = 0.0
	if choice.planted:
		harvests += 1
		choice.planted = false
		a.food = 2
		a.seed = true
		world.society.discover(world, a, "Agriculture")
		world._remember(a, "I harvested grain and kept seed.")
	else:
		a.seed = false
		choice.planted = true
		world.society.discover(world, a, "Sowing")
		world._remember(a, "I sowed seed near home.")
	return true

func plan(world, a: Dictionary, tree_distance: float) -> bool:
	if a.destination >= 0 or a.until > world.elapsed:
		return false
	if a.action not in ["forage", "explore", "share"]:
		return false
	if a.hunger < 0.68 and _farm(world, a):
		return true
	return a.action == "forage" and a.food == 0 and _hunt(world, a, tree_distance)

# Resolve only the local candidate that was selected. No remote retargeting.
func attempt(w,a:Dictionary) -> bool:
	if a.action=="hunt":
		if living<=REFUGE or a.food>=2: return false
		for deer in animals:
			if deer.alive and deer.pos.distance_to(a.target)<=1.6 and deer.pos.distance_to(a.pos)<=2.2 and w.elapsed-deer.born_at>=8:
				deer.alive = false
				deer.due = w.elapsed+_rng.randf_range(12,23)
				hunts += 1
				living -= 1
				a.food = 2
				w.society.discover(w,a,"Tracking")
				w.society.discover(w,a,"Hunting")
				w._remember(a,"I hunted a deer for food.")
				return true
		return false
	for plot in plots:
		if plot.pos!=a.target or plot.pos.distance_to(a.pos)>1.8: continue
		if a.action=="plant" and not plot.planted and a.seed:
			a.seed = false
			plot.planted = true
			plot.growth = 0.
			w.society.discover(w,a,"Sowing")
			w._remember(a,"I sowed seed near home.")
			return true
		if a.action=="harvest" and plot.planted and plot.growth>=1 and a.food<2:
			plot.planted = false
			plot.growth = 0.
			a.food = 2
			a.seed = true
			harvests += 1
			w.society.discover(w,a,"Agriculture")
			w._remember(a,"I harvested grain and kept seed.")
			return true
	return false

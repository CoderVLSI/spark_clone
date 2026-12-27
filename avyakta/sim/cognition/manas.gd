extends RefCounted
## Current dangers and mobile objects expire at the next sample. A stationary
## food estimate can survive briefly out of view, with declining confidence.
const SIGHT = preload("res://sim/cognition/observation.gd")
const TTL := 18.0

static func integrate(state: Dictionary, obs: Dictionary) -> void:
	if not state.has("sites"):
		state.sites = {}
		for p in obs.get("recalled", []):
			state.sites[p] = {"pos": p, "time": obs.time, "source": "recalled",
				"stock": 1, "confidence": 0.35}
	var seen := {}
	for tree in obs.trees:
		seen[tree.pos] = true
		state.sites[tree.pos] = tree.duplicate()
	for p in state.sites.keys():
		if seen.has(p):
			continue
		var item: Dictionary = state.sites[p]
		var age: float = obs.time - item.time
		if age >= TTL or SIGHT.visible(obs.pos, p, obs.radius):
			state.sites.erase(p)
			continue
		if item.source == "observed":
			item.source = "inferred"
		item.confidence = (0.35 if item.source == "recalled" else 0.6) * (1 - age / TTL)

static func _candidate(action: String, target: Vector2, label: String, confidence := 1.0, recipient := -1) -> Dictionary:
	return {"action": action, "target": target, "recipient": recipient, "label": label,
		"confidence": confidence}

static func _nearest(p: Vector2, items: Array, flag := "") -> Dictionary:
	var best := INF
	var choice := {}
	for item in items:
		if not flag.is_empty() and not item[flag]:
			continue
		var d := p.distance_squared_to(item.pos)
		if d < best:
			best = d
			choice = item
	return choice

static func options(state: Dictionary, obs: Dictionary) -> Array:
	integrate(state, obs)
	var p: Vector2 = obs.pos
	var danger := _nearest(p, obs.dangers)
	if not danger.is_empty() and p.distance_to(danger.pos) <= danger.radius + 2.5:
		var away: Vector2 = danger.pos.direction_to(p)
		if away.is_zero_approx():
			away = Vector2.RIGHT
		return [_candidate("flee", p + away * 7, danger.kind, danger.confidence)]
	# Keep exploring in one direction between decisions, turning at obstacles.
	var direction: Vector2 = obs.facing
	if direction.is_zero_approx():
		direction = Vector2.from_angle(obs.id * 2.4)
	for i in 8:
		var next := p + direction * 4
		if next.length() < 47.0 and SIGHT.visible(p, next, 5.0):
			break
		direction = direction.rotated(0.8)
	var out := [_candidate("explore", p + direction * 6, "open ground"), _candidate("rest", p, "body")]
	if obs.food < 2:
		var best := INF
		var site := {}
		for tree in state.sites.values():
			if tree.stock <= 0:
				continue
			var cost := p.distance_to(tree.pos) / maxf(0.05, tree.confidence)
			if cost < best:
				best = cost
				site = tree
		if not site.is_empty():
			out.append(_candidate("forage", site.pos, site.source + " tree", site.confidence))
		var field := _nearest(p, obs.plots, "ripe")
		if not field.is_empty():
			out.append(_candidate("harvest", field.pos, "ripe grain", field.confidence))
	if obs.food == 0:
		var deer := _nearest(p, obs.deer)
		if not deer.is_empty():
			out.append(_candidate("hunt", deer.pos, "deer", deer.confidence))
	if obs.seed:
		var vacant := _nearest(p, obs.plots.filter(func(plot): return not plot.planted))
		if not vacant.is_empty():
			out.append(_candidate("plant", vacant.pos, "field", vacant.confidence))
	if obs.food > 0 and obs.sharing and obs.hunger < 0.45:
		var friend := _nearest(p, obs.others, "hungry")
		if not friend.is_empty():
			out.append(_candidate("share", friend.pos, "hungry neighbor", friend.confidence, friend.id))
	# Reject routes crossing a perceived hazard over the next stride.
	for i in range(out.size() - 1, -1, -1):
		var next := p.move_toward(out[i].target, 2.2)
		if next == p:
			continue
		for h in obs.dangers:
			if next.distance_to(h.pos) < h.radius + 0.6:
				out.remove_at(i)
				break
	return out

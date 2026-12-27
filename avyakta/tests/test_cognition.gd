extends SceneTree

const Mind = preload("res://sim/cognition/mind.gd")

class Island:
	var agents := [{"id": 1, "life": 1, "pos": Vector2(0, 15), "facing": Vector2.RIGHT,
		"hunger": 0.58, "hp": 1.0, "food": 0, "seed": false, "region": 0,
		"genes": {"perception": 0.5}, "memory": ["observer story"]}]
	var trees := []
	var fruit := []
	var fires := []
	var hazards := []
	var ecology := {"plots": [], "animals": []}
	var allow_sharing := true
	var elapsed := 0.0

func _sensors() -> void:
	var w := Island.new()
	var a: Dictionary = w.agents[0]
	a.genes.perception = 1.0
	a.pos = Vector2(0, 2)
	w.trees = [Vector2(4, 3), Vector2(12, -8), Vector2(20, 20)]
	w.fruit = [8, 1, 1]
	w.fires = [Vector2(12, -8)]
	w.hazards = [Vector2(45, 0)]
	w.agents.append({"id": 2, "pos": Vector2(-1, 4), "hunger": 0.63, "memory": ["private"]})
	w.agents.append({"id": 3, "pos": Vector2(0, 25), "hunger": 0.77})
	var obs := Mind.observe(w, a)
	assert(obs.trees.size() == 1 and obs.trees[0].index == 0 and obs.trees[0].stock == 2)
	assert(obs.dangers.is_empty() and obs.others.size() == 1)
	assert(not obs.has("memory") and not obs.others[0].has("memory"))
	w.fruit[1] = 0
	w.fruit[2] = 0
	w.agents[2].hunger = 0
	assert(obs == Mind.observe(w, a))
	var state := {}
	assert(Mind.choose(state, obs, "adaptive").action == "forage")
	w.elapsed = 1
	a.pos = Vector2(24, 14)
	Mind.choose(state, Mind.observe(w, a), "adaptive")
	assert(state.sites[w.trees[0]].source == "inferred")
	assert(state.sites[w.trees[0]].confidence < obs.trees[0].confidence)
	w.elapsed = 21
	Mind.choose(state, Mind.observe(w, a), "adaptive")
	assert(not state.sites.has(w.trees[0]))
	w.fires.append(a.pos)
	assert(Mind.choose(state, Mind.observe(w, a), "adaptive").action == "flee")

func _policy() -> void:
	var w := Island.new()
	var a: Dictionary = w.agents[0]
	w.ecology.animals = [{"pos": a.pos + Vector2.RIGHT, "alive": true}]
	assert(Mind.choose({}, Mind.observe(w, a), "adaptive").action == "hunt")
	w.ecology.animals.clear()
	w.ecology.plots = [{"pos": a.pos + Vector2.RIGHT, "region": 0, "growth": 1, "planted": true}]
	assert(Mind.choose({}, Mind.observe(w, a), "adaptive").action == "harvest")
	w.ecology.plots[0].growth = 0
	w.ecology.plots[0].planted = false
	a.seed = true
	assert(Mind.choose({}, Mind.observe(w, a), "adaptive").action == "plant")
	w.ecology.plots.clear()
	a.hunger = 0.1
	a.food = 1
	w.agents.append({"id": 5, "pos": a.pos + Vector2.RIGHT, "hunger": 0.7})
	var choice := Mind.choose({}, Mind.observe(w, a), "adaptive")
	assert(choice.action == "share" and choice.recipient == 5)
	w.allow_sharing = false
	assert(Mind.choose({}, Mind.observe(w, a), "adaptive").action != "share")

func _feedback() -> void:
	var w := Island.new()
	var obs := Mind.observe(w, w.agents[0])
	var state := {}
	var plan := Mind.choose(state, obs, "adaptive")
	assert(plan.action == "explore" and state.model.is_empty() and state.episodes.is_empty())
	var risk: float = plan.prediction.risk
	plan.prediction.risk = 0.0
	assert(state.pending.prediction.risk == risk)
	var matched := bytes_to_var(var_to_bytes(state)) as Dictionary
	var blocked := state.duplicate(true)
	var delayed := state.duplicate(true)
	var substituted := state.duplicate(true)
	var outcome := obs.duplicate(true)
	outcome.time += 1.0
	outcome.hunger = 0.63
	var low := Mind.learn(blocked, outcome, "explore", "adaptive")
	outcome.pos.x += 1.1
	var mid := Mind.learn(delayed, outcome, "explore", "adaptive")
	outcome.pos.x += 1.1
	var high := Mind.learn(matched, outcome, "explore", "adaptive")
	assert(high > mid and mid > low)
	assert(Mind.learn(state, outcome, "explore", "adaptive") == high and state == matched)
	assert(state.model[plan.key].risk > 0 and state.motor.explore.n == 1)
	assert(state.episodes[0].expected.risk == risk and state.episodes[0].actual.hunger == 0.63)
	Mind.learn(substituted, outcome, "migrate", "adaptive")
	assert(substituted.model.is_empty() and substituted.issued == "migrate")
	assert(substituted.episodes[0].requested == "explore" and substituted.episodes[0].issued == "migrate")
	assert(substituted.agency == 0.5)
	for mode in ["no_self", "no_memory", "frozen"]:
		var other := {}
		Mind.choose(other, obs, mode)
		Mind.learn(other, outcome, "explore", mode)
		assert(other.motor.is_empty() == (mode != "no_memory"))
		assert(other.model.is_empty() == (mode == "frozen"))
		assert(other.episodes.is_empty() == (mode == "no_memory"))
	for i in 15:
		var next := Mind.choose(state, obs, "adaptive")
		Mind.learn(state, outcome, next.action, "adaptive")
	assert(state.episodes.size() == 12)
	obs.life += 1
	Mind.choose(state, obs, "adaptive")
	assert(state.episodes.is_empty() and state.model.is_empty() and state.motor.is_empty())
	assert(state.agency == 0.5 and state.sites.is_empty())

func _relief() -> void:
	var w := Island.new()
	var obs := Mind.observe(w, w.agents[0])
	for carried in [0, 1]:
		obs.food = carried
		var state := {}
		var next := Mind.choose(state, obs, "adaptive")
		var outcome := obs.duplicate(true)
		outcome.time = 1.0
		outcome.food = 0
		outcome.hunger = 0.08
		Mind.learn(state, outcome, next.action, "adaptive")
		assert(state.relief == ("likely ate" if carried else "likely received help"))
		assert(state.episodes[0].relief == state.relief)

func _init() -> void:
	_sensors()
	_policy()
	_feedback()
	_relief()
	print("PASS cognition sensors, decay, candidates, ownership, adaptation and motor evidence")
	quit()

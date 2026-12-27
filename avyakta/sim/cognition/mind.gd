extends RefCounted
## No observer, event labels, RNG or archive enter the resident policy.
const OBSERVATION = preload("res://sim/cognition/observation.gd")
const ATTENTION = preload("res://sim/cognition/manas.gd")
const MEMORY = preload("res://sim/cognition/citta.gd")
const MODEL = preload("res://sim/cognition/buddhi.gd")
const MOTOR = preload("res://sim/cognition/ahamkara.gd")

static func observe(w, a: Dictionary) -> Dictionary:
	return OBSERVATION.capture(w, a)

static func _ensure(state: Dictionary, obs: Dictionary) -> void:
	if state.get("id") != obs.id or state.get("life") != obs.life:
		state.clear()
		state.merge({"id": obs.id, "life": obs.life, "model": {}, "motor": {},
			"episodes": [], "attention": "", "agency": 0.5, "issued": "", "relief": "none", "pending": {}})

static func _body(obs: Dictionary) -> Dictionary:
	return {"pos": obs.pos, "time": obs.time, "hp": obs.hp, "food": obs.food,
		"hunger": obs.hunger}

static func choose(state: Dictionary, obs: Dictionary, policy: String) -> Dictionary:
	_ensure(state, obs)
	var best := {}
	for candidate in ATTENTION.options(state, obs):
		MODEL.evaluate(state, obs, candidate, policy)
		if best.is_empty() or candidate.score > best.score:
			best = candidate
	best.body = _body(obs)
	state.pending = best.duplicate(true)
	state.attention = best.label
	return best

static func learn(state: Dictionary, obs: Dictionary, issued: String, policy: String) -> float:
	_ensure(state, obs)
	if state.pending.is_empty():
		return 0.5
	state.issued = issued
	state.agency = MOTOR.attribute(state, obs, issued, policy)
	if policy != "frozen":
		MODEL.learn(state, obs, issued)
	if policy != "no_memory":
		MEMORY.store(state, _body(obs), issued)
	state.pending = {}
	return state.agency

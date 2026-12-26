extends RefCounted
## Observer-only forecasts. At each life’s first sample and every ten seconds
## thereafter, predict hunger >= 0.60 at any of the NEXT ten one-second samples.
## Completed windows alone train that life. Rebirth discards partial windows,
## even if the threshold was already reached. No world or agent references kept.

const WINDOW := 10
const LIMIT := 0.60
# Fixed, untuned prior means, each worth four observations. The current rules
# increase hunger by at most .15 in ten seconds and stored food is eaten first.
const PRIORS := [0.025, 0.05, 0.45, 0.85]
const WEIGHT := 4.0

var lives := {}
var scored := 0
var censored := 0
var brier_sum := 0.0
var persistence_sum := 0.0
var predicted_sum := 0.0
var hits := 0

func setup(world) -> void:
	lives.clear()
	scored = 0
	censored = 0
	brier_sum = 0.0
	persistence_sum = 0.0
	predicted_sum = 0.0
	hits = 0
	for a in world.agents:
		_begin(a)

func _begin(a: Dictionary) -> void:
	var state := {"life": a.life, "counts": [0,0,0,0], "hits": [0,0,0,0]}
	lives[a.id] = state
	_predict(state, a)

func _predict(state: Dictionary, a: Dictionary) -> void:
	var group := 0
	if a.hunger >= 0.45:
		group = 1 if a.food > 0 else (3 if a.hunger >= LIMIT else 2)
	state.group = group
	state.risk = (PRIORS[group] * WEIGHT + state.hits[group]) / (WEIGHT + state.counts[group])
	state.persistence = int(a.hunger >= LIMIT)
	state.hunger = a.hunger
	state.food = a.food
	state.remaining = WINDOW
	state.hit = false

func tick(world) -> void:
	for a in world.agents:
		if not lives.has(a.id):
			_begin(a)
			continue
		var state: Dictionary = lives[a.id]
		if state.life != a.life:
			censored += 1
			_begin(a)
			continue
		state.hit = state.hit or a.hunger >= LIMIT
		state.remaining -= 1
		if state.remaining > 0:
			continue
		var outcome := int(state.hit)
		brier_sum += (state.risk - outcome) ** 2
		persistence_sum += (state.persistence - outcome) ** 2
		predicted_sum += state.risk
		hits += outcome
		scored += 1
		state.counts[state.group] += 1
		state.hits[state.group] += outcome
		_predict(state, a)

func describe(a: Dictionary) -> String:
	var state: Dictionary = lives.get(a.id, {})
	if state.get("life") != a.life:
		return "Hunger forecast awaiting first sample"
	return "Hunger ≥60%% within 10s · %.1f%% chance\nStart %.0f%% · food %d · %d similar windows" % [
		100 * state.risk, 100 * state.hunger, state.food, state.counts[state.group]]

func summary() -> String:
	if scored == 0:
		return "Hunger forecasts · awaiting 10s windows"
	return "Brier %.3f · persistence %.3f\nMean %.1f%% · actual %.1f%% · n=%d" % [
		brier_sum / scored, persistence_sum / scored, 100 * predicted_sum / scored,
		100.0 * hits / scored, scored]

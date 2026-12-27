extends RefCounted
## Each mind owns an independent short history. Similar episodes can alter
## action selection even when no narrative memory was recorded by the world.
const LIMIT := 12

static func retrieve(state: Dictionary, candidate: Dictionary, obs: Dictionary) -> float:
	var score := 0.0
	var mass := 1.0
	for event in state.episodes:
		if event.issued != candidate.action:
			continue
		var age: float = obs.time - event.time
		var distance: float = obs.pos.distance_to(event.place)
		if age > 24 or distance > 12:
			continue
		var weight: float = event.confidence / (1 + age / 5 + distance / 3)
		var actual: Dictionary = event.actual
		var before: Dictionary = event.context
		var gain: float = 4 * (actual.hp - before.hp) + 2 * (before.hunger - actual.hunger)
		if event.issued != "share":
			gain += 0.35 * (actual.food - before.food)
		if actual.pos.distance_to(before.pos) < 0.3 and event.issued != "rest":
			gain -= 0.35
		score += weight * clampf(gain, -1, 1)
		mass += weight
	return score / mass

static func store(state: Dictionary, actual: Dictionary, issued: String) -> void:
	var choice: Dictionary = state.pending
	var b: Dictionary = choice.body
	state.episodes.push_front({"id": state.id, "life": state.life, "time": b.time,
		"place": b.pos, "context": b, "source": choice.label, "confidence": choice.confidence,
		"requested": choice.action, "issued": issued, "expected": choice.prediction,
		"actual": actual, "agency": state.agency, "relief": state.relief})
	if state.episodes.size() > LIMIT:
		state.episodes.pop_back()

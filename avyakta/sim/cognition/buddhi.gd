extends RefCounted
## One-step local dynamics. Priors are rules of thumb. Residuals are learned
## separately by action, reach and carried food, in the intended heading frame.
const MOTOR = preload("res://sim/cognition/ahamkara.gd")
const MEMORY = preload("res://sim/cognition/citta.gd")

static func evaluate(state: Dictionary, obs: Dictionary, c: Dictionary, policy: String) -> void:
	var p: Vector2 = obs.pos
	var d := p.distance_to(c.target)
	var heading := p.direction_to(c.target)
	var action: String = c.action
	var key := "%s/%d/%d" % [action, int(d < 2.0), int(obs.food > 0)]
	var row: Dictionary = state.model.get(key, {})
	var control := MOTOR.control(state, action)
	var stride := MOTOR.speed(state, action) * (0.6 + control * 0.5)
	var uncertainty := 1 / sqrt(1.0 + row.get("n", 0))
	var hunger: float = obs.hunger + (0.009 if action == "rest" else 0.015)
	var hp: float = obs.hp
	var food := float(obs.food)
	var income := action in ["forage", "hunt", "harvest"]
	if income and d < 2.0:
		food += (2.0 - food) * c.confidence * control
	if action == "share" and d < 3.5:
		food -= 0.9
	if hunger > 0.48 and food >= 0.5:
		hunger -= 0.55
		food -= 1
	if action == "rest" and hunger < 0.75:
		hp += 0.05
	if hunger >= 1:
		hp -= 0.065
	hunger = clampf(hunger + row.get("hunger", 0.0), 0, 1)
	var risk := clampf(0.5 + 6 * (hunger - 0.60) + row.get("risk", 0.0), 0.01, 0.99)
	var pred := {"hunger": hunger, "risk": risk,
		"hp": clampf(hp + row.get("hp", 0.0), 0, 1),
		"food": clampf(food + row.get("food", 0.0), 0, 2),
		"pos": p + heading * clampf(stride + row.get("motion", 0.0), 0, d)}
	var score: float = 4 * pred.hp - 2 * pred.hunger - 1.5 * risk + 0.16 * pred.food
	var approach := clampf(d - pred.pos.distance_to(c.target), 0, 2.2) / 2.2
	var access: float = (0.55 + 0.45 * approach) * c.confidence / (1 + d * 0.1)
	if income:
		score += access * (0.38 + obs.hunger * 1.2)
	elif action == "explore":
		score += 0.08 * approach
	elif action == "plant":
		score += 0.55 * access
	elif action == "share":
		score += 0.66 * access
	if policy != "no_memory":
		score += 0.45 * MEMORY.retrieve(state, c, obs)
	c.key = key
	c.prediction = pred
	c.confidence *= 1.0 - 0.45 * uncertainty
	c.score = score - 0.05 * uncertainty + 0.1 * (control - 0.8)

static func learn(state: Dictionary, obs: Dictionary, issued: String) -> void:
	var choice: Dictionary = state.pending
	if choice.action != issued:
		return # The command we forecast was never tried.
	var row: Dictionary = state.model.get(choice.key, {"n": 0})
	row.n += 1
	var rate := 1 / minf(12.0, row.n + 3.0)
	var pred: Dictionary = choice.prediction
	for field in ["hunger", "hp", "food"]:
		row[field] = row.get(field, 0.0) + rate * (obs[field] - pred[field])
	row.risk = row.get("risk", 0.0) + rate * (int(obs.hunger >= 0.60) - pred.risk)
	var heading: Vector2 = choice.body.pos.direction_to(choice.target)
	row.motion = row.get("motion", 0.0) + rate * heading.dot(obs.pos - pred.pos)
	state.model[choice.key] = row

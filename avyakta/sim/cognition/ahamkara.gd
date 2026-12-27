extends RefCounted
## A motor model learns stride and control from the resident's own action
## feedback. A compatible displacement is evidence, not a causal label.

static func speed(state: Dictionary, action: String) -> float:
	return state.motor.get(action, {}).get("speed", 4.6 if action == "flee" else 2.2)

static func control(state: Dictionary, action: String) -> float:
	return state.motor.get(action, {}).get("control", 0.8)

static func attribute(state: Dictionary, obs: Dictionary, issued: String, policy: String) -> float:
	var choice: Dictionary = state.pending
	var before: Dictionary = choice.body
	# Changes in hunger are distinct from movements. No intervention labels
	# or other residents' inventories are available to the learner.
	state.relief = "none"
	if policy != "no_self" and before.hunger - obs.hunger > 0.15:
		if issued in ["forage", "harvest", "hunt", "share"]:
			state.relief = "ambiguous"
		elif obs.food < before.food:
			state.relief = "likely ate"
		else:
			state.relief = "likely received help"
	var delta: Vector2 = obs.pos - before.pos
	var action: String = choice.action
	var length := delta.length()
	var stride := speed(state, issued)
	var aim: Vector2 = before.pos.direction_to(choice.target)
	var evidence := 0.5
	var aligned := 0.0
	# No direction can be inferred for a substituted command whose target
	# was never sensed. A still body at rest also admits multiple explanations.
	if policy != "no_self" and issued == action:
		if issued == "rest" or aim.is_zero_approx():
			evidence = 0.5 if length < 0.2 else 0.05
		else:
			aligned = delta.dot(aim)
			var error := (delta - stride * aim).length() / stride
			evidence = clampf(0.95 - 0.9 * error, 0.05, 0.95)
			if before.pos.distance_to(choice.target) < stride and length < stride:
				evidence = lerpf(evidence, 0.5, 0.5)
	# Freeze the attribution before adaptation. Only aligned, plausible
	# strides inform speed. Blocked commands can still lower control.
	if policy not in ["no_self", "frozen"] and issued == action:
		var body: Dictionary = state.motor.get(issued, {"speed": stride, "n": 0, "control": 0.8})
		body.n += 1
		body.control = lerpf(body.control, evidence, 1.0 / minf(body.n + 3, 14))
		if aligned > stride * 0.65 and evidence > 0.65:
			body.speed = lerpf(stride, aligned, 0.15)
		state.motor[issued] = body
	return evidence

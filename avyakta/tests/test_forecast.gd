extends SceneTree

const Forecast = preload("res://sim/forecast.gd")

class Sample:
	var agents := [
		{"id": 0, "life": 1, "hunger": 0.51, "food": 0},
		{"id": 1, "life": 1, "hunger": 0.51, "food": 0}]

func _init() -> void:
	var world := Sample.new()
	var model := Forecast.new()
	var before := world.agents.duplicate(true)
	model.setup(world)
	assert(model.scored == 0 and "awaiting" in model.summary())
	var prior: float = model.lives[0].risk
	assert(prior == model.lives[1].risk)
	# A one-second crossing counts. It cannot update the prediction in place.
	for second in 9:
		world.agents[0].hunger = 0.60 if second == 3 else 0.51
		model.tick(world)
		assert(model.lives[0].risk == prior and model.scored == 0)
	model.tick(world)
	assert(world.agents == before)
	assert(model.scored == 2 and model.hits == 1 and model.persistence_sum == 1.0)
	assert(is_equal_approx(model.brier_sum, prior ** 2 + (1 - prior) ** 2))
	assert(is_equal_approx(model.predicted_sum, 2 * prior))
	assert(model.lives[0].risk > prior and model.lives[1].risk < prior)
	assert("n=2" in model.summary() and "1 similar" in model.describe(world.agents[0]))
	# A death on the final sample censors even a previously observed crossing.
	for second in 9:
		world.agents[0].hunger = 0.8
		model.tick(world)
	world.agents[0].life = 2
	world.agents[0].hunger = 0.51
	world.agents[1].hunger = 0.60
	assert("awaiting" in model.describe(world.agents[0]))
	model.tick(world)
	assert(model.censored == 1 and model.scored == 3 and model.hits == 2)
	assert(model.lives[0].risk == prior and "0 similar" in model.describe(world.agents[0]))
	# Hunger high only at forecast issuance is excluded from the outcome.
	world.agents[1].hunger = 0.2
	for i in 10:
		model.tick(world)
	assert(model.persistence_sum == 3.0 and model.hits == 2 and model.scored == 5)
	model.setup(world)
	assert(model.censored == 0 and model.scored == 0 and model.hits == 0)
	assert(model.brier_sum == 0.0 and model.persistence_sum == 0.0)
	print("PASS prospective hunger forecasts, per-life learning and censoring")
	quit()

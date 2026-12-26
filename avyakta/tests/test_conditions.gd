extends SceneTree

const World = preload("res://sim/world.gd")
const ZERO := {"age": 0, "hunger": 0, "fire": 0, "flood": 0, "war": 0}

func _init() -> void:
	var baseline := World.new()
	assert(not baseline.recall_sites and baseline.allow_sharing)
	baseline.setup(108)
	var replay := World.new()
	replay.allow_sharing = true
	replay.recall_sites = false
	replay.setup(108)
	baseline.advance(4)
	for i in 80:
		replay.advance(0.05)
	assert(replay.agents == baseline.agents and replay._rng.state == baseline._rng.state)
	assert(replay.deaths == baseline.deaths and replay.shares == baseline.shares)
	for recall in [false, true]:
		for sharing in [false, true]:
			_condition(recall, sharing)
	_null_effects()
	_causes()
	print("PASS paired controls, null effects, condition isolation and event accounting")
	quit()

func _condition(recall: bool, sharing: bool) -> void:
	var w := World.new()
	w.recall_sites = recall
	w.allow_sharing = sharing
	w.setup(42)
	assert(w.research_seed == 42)
	var prior: Dictionary = w.agents[0]
	prior.known = [3, 5]
	prior.food = 2
	prior.seed = true
	prior.memory = ["I remember."]
	prior.age = prior.lifespan
	w._live(prior)
	var child: Dictionary = w.agents[0]
	prior.known.clear()
	assert(child.known == ([3, 5] if recall else []))
	assert(w.recalled_births == int(recall) and w.deaths.age == 1)
	assert(child.memory.is_empty() and child.highlights.is_empty())
	assert(child.food == 0 and not child.seed and child.thought.is_empty())

	var donor: Dictionary = w.agents[1]
	var friend: Dictionary = w.agents[2]
	donor.pos = Vector2(0, 10)
	friend.pos = Vector2(0, 11)
	donor.food = 1
	donor.generosity = 1.0
	donor.hunger = 0.1
	friend.hunger = 0.8
	w._live(donor)
	assert(w.shares == int(sharing))
	assert((friend.hunger < 0.5) == sharing)
	assert(donor.karma == int(sharing))

	donor.food = 1
	friend.hunger = 0.8
	w.apply_decisions([{"action": "share", "id": 1, "life": 1, "thought": "Offer food."}])
	assert((donor.thought == "Offer food.") == sharing)
	w._live(donor)
	assert(w.shares == 2 * int(sharing))
	assert((friend.hunger < 0.5) == sharing)
	# An already queued action must also stop when the treatment changes.
	donor.action = "share"
	donor.food = 1
	donor.recipient = 2
	friend.hunger = 0.8
	w.allow_sharing = false
	w._live(donor)
	assert(friend.hunger == 0.8 and donor.action != "share")
	w.setup(99)
	assert(w.research_seed == 99 and w.recall_sites == recall and not w.allow_sharing)
	assert(w.deaths == ZERO and w.shares == 0 and w.recalled_births == 0)

func _null_effects() -> void:
	# No food recipient and no discovered tree means neither switch can act.
	var control := World.new()
	var treatment := World.new()
	treatment.allow_sharing = false
	treatment.recall_sites = true
	for w in [control, treatment]:
		w.setup(842)
		for a in w.agents:
			a.hunger = 0.1
		w.agents[1].food = 1
		w.agents[1].generosity = 1.0
		w.agents[1].pos = Vector2(0, 10)
		w._live(w.agents[1])
		w.agents[0].age = w.agents[0].lifespan
		w._live(w.agents[0])
		assert(w.recalled_births == 0 and w.shares == 0)
	assert(control.agents == treatment.agents and control._rng.state == treatment._rng.state)

func _causes() -> void:
	var w := World.new()
	w.setup(113)
	for i in 5:
		var a: Dictionary = w.agents[i]
		a.pos = Vector2(0, 10)
		a.hp = 0.001
		match i:
			0: a.age = a.lifespan
			1: a.hunger = 1.0
			2:
				w.fires.append(w.trees[0])
				a.pos = w.trees[0]
			3: a.pos = w.hazards[0]
			4: a.war_wound = true
		w._live(a)
	assert(w.rebirths == 5)
	for cause in ZERO:
		assert(w.deaths[cause] == 1)

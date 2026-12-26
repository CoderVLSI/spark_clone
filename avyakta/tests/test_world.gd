extends SceneTree

const World = preload("res://sim/world.gd")

func _init() -> void:
	var w := World.new()
	w.setup(42)
	assert(w.agents.size() == 100 and w.trees.size() == 16)
	assert(JSON.parse_string(JSON.stringify(w.observations())).size() == 100)
	var twin := World.new()
	twin.setup(42)
	for i in 160:
		twin.advance(0.05)
	w.advance(8.0)
	assert(w.agents == twin.agents)
	var a: Dictionary = w.agents[0]
	a.pos = Vector2(0, 10)
	a.hunger = 0.1
	var rest := {"id": 0, "life": 1, "action": "rest", "thought": "Safe here."}
	w.apply_decisions([null, {}, {"id": -1}, rest])
	w.advance(0.2)
	assert(a.action == "rest" and a.thought == rest.thought)
	a.karma = 5
	a.hp = 0.01
	a.pos = w.hazards[0]
	w.advance(0.1)
	var child: Dictionary = w.agents[0]
	assert(child.life == 2 and child.karma == 5 and child.memory.is_empty())
	assert(absf(child.generosity - a.generosity) <= 0.081)
	w.apply_decisions([rest])
	assert(child.thought == "")
	var b: Dictionary = w.agents[1]
	b.pos = Vector2(0, 12)
	b.hunger = 0.75
	b.food = 0
	child.pos = b.pos
	child.food = 1
	child.hunger = 0.1
	w.apply_decisions([{"id": 0, "life": 2, "action": "share", "thought": "Offer fruit."}])
	w.advance(0.1)
	assert(child.karma == 6 and b.hunger < 0.3)
	w.advance(24)
	assert(w.flooding)
	w.advance(8)
	assert(not w.flooding)
	for i in 225:
		w.advance(1.0)
		for agent in w.agents:
			assert(agent.pos.length() <= 48.0 and agent.pos.distance_to(World.SHRINE) >= 9.0)
			assert(agent.hunger >= 0.0 and agent.hunger <= 1.0)
			assert(agent.memory.size() <= 4)
	assert(w.rebirths >= 100)
	print("PASS world. ", w.rebirths, " rebirths. ", w.events.slice(0, 3))
	quit()

extends SceneTree

func _init() -> void:
	var w = preload("res://sim/world.gd").new()
	w.setup(42)
	w.advance(14.9)
	assert(w.fires.is_empty() and w.observations()[0].fire_distance == null)
	w.advance(0.1)
	assert(w.fires.size() == 1)
	var site: Vector2 = w.fires[0]
	var index: int = w.trees.find(site)
	assert(index >= 0 and w.fruit[index] == 0)
	var a: Dictionary = w.agents[0]
	a.pos = site
	a.hp = 1.0
	a.hot = false
	assert(w.observations()[0].fire_distance == 0.0)
	w.advance(0.1)
	assert(a.hp < 1 and a.action == "flee" and a.pos != site)
	assert(a.memory[0].contains("Fire"))
	a.hp = 0.01
	w.advance(0.1)
	assert(w.agents[0].life > a.life)
	assert(str(w.events).contains("died of fire"))
	w.advance(2.8)
	assert(w.fires.size() == 2)
	w.advance(7)
	assert(site not in w.fires and not w.fires.is_empty() and w.fruit[index] == 0)
	w.advance(7)
	assert(w.flooding and w.fires.is_empty())
	# Isolate the regrowth tick from foragers and regional drought.
	w.advance(7.9)
	for resident in w.agents:
		resident.next = w.elapsed + 0.2
	w.society._time = 29
	w.advance(.1)
	w.society._time = 40
	assert(w.fruit[index] > 0)
	w.advance(15)
	assert(w.fires.size() == 1)
	print("PASS fire spread, memory, escape, death, burnout, flood and regrowth.")
	quit()

extends SceneTree

class Village:
	var agents := []
	var elapsed := 0.0
	func _remember(a, message):
		a.memory.append(message)

func _init() -> void:
	var t := preload("res://sim/tradition.gd").new()
	var w := Village.new()
	for i in 100:
		w.agents.append({"id": i, "life": 1, "name": "Voice%d" % i, "lifespan": 100.0,
			"memory": [], "pos": Vector2(i, 0)})
	t.setup(w)
	for i in 5:
		assert(w.agents[i].age == 0.0)
	w.agents.resize(3)
	var child: Dictionary = w.agents[0]
	child.age = 5.0
	for i in [1, 2]:
		w.agents[i].age = 70.0
		w.agents[i].heard_in = "Satya"
	t.tick(w)
	assert(child.teller == "Voice1" and child.tale == 1)
	assert(child.memory.size() == 1)
	for sample in [[159, "Satya"], [160, "Treta"], [279, "Treta"], [280, "Dvapara"],
			[359, "Dvapara"], [360, "Kali"], [399, "Kali"], [400, "Satya"]]:
		w.elapsed = sample[0]
		t.tick(w)
		assert(t.yuga == sample[1])
		for tale in 3:
			child.tale = tale
			var stories := []
			for stage in [[5, "Child"], [18, "Youth"], [50, "Adult"], [85, "Elder"]]:
				child.age = stage[0]
				assert(t.stage(child) == stage[1])
				var s := t.story(child)
				assert(s not in stories and s.length() <= 300)
				stories.append(s)
	child.life += 1
	child.age = 0.0
	t.born(child)
	assert(child.memory.is_empty() and child.teller.is_empty() and not t.story(child).is_empty())
	child.pos = Vector2(100, 0)
	child.age = 15.0
	t.tick(w)
	assert(child.heard_in.is_empty())
	child.age = 35.0
	t.tick(w)
	assert(child.heard_in == "Satya" and child.memory.size() == 1)
	print("PASS tradition")
	quit()

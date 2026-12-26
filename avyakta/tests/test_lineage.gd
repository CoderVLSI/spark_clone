extends SceneTree

func _init() -> void:
	var w = preload("res://sim/world.gd").new()
	w.setup(42)
	var family = w.lineage
	for a in w.agents:
		a.age = 0.0
	var p: Dictionary = w.agents[1]
	var q: Dictionary = w.agents[2]
	for parent in [p, q]:
		parent.pos = Vector2(parent.id, 15)
		parent.hunger = 0.1
		parent.age = parent.lifespan * 0.5
	family.tick(w)
	assert(q.bonds["1:1"] == p.bonds["2:1"])
	var a: Dictionary = w.agents[0]
	w._remember(a, "I discovered a fruit tree.")
	for n in 5:
		w._remember(a, "I shared fruit with friend %d." % n)
	assert(not a.memory.has("I discovered a fruit tree."))
	a.age = a.lifespan
	w.advance(0.1)
	var child: Dictionary = w.agents[0]
	assert(child.parents == ["1:1", "2:1"])
	assert(child.memory.is_empty() and child.highlights.is_empty())
	assert(child.life == 2 and p.children == ["0:2"] and q.children == p.children)
	assert(family._related(p, child))
	for trait_name in ["vigor", "perception"]:
		var mid: float = (p.genes[trait_name] + q.genes[trait_name]) * 0.5
		assert(absf(child.genes[trait_name] - mid) <= 0.05001)
	assert(is_equal_approx(child.lifespan, 120.0 + 140.0 * child.genes.vigor))
	assert(family.describe(child).contains(p.name))
	assert(family.previous(child, 0).contains("fruit tree"))
	assert(not family.previous(child, 0).contains("life 2"))
	child.age = child.lifespan
	w.advance(0.1)
	var next: Dictionary = w.agents[0]
	assert(next.parents.is_empty() and next.bonds.is_empty())
	assert(not p.bonds.has("0:2") and p.children == ["0:2"])
	assert(family.previous(next, 0).contains(p.name))
	assert(family.previous(next, 1).contains("fruit tree"))
	assert(family.previous(next, 2).begins_with("No earlier"))
	assert(JSON.parse_string(JSON.stringify(family.records)).size() == 102)
	w.setup(42)
	assert(family.records.size() == 100 and w.agents[0].children.is_empty())
	print("PASS lineage")
	quit()

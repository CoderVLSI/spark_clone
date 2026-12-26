extends SceneTree

func _init() -> void:
	var w = preload("res://sim/world.gd").new()
	w.setup(42)
	var e = w.ecology
	assert(e.animals.size() == 24 and e.plots.size() == 8)
	var origin = e.animals[0].pos
	for second in 150:
		w.advance(1.0)
		if second == 0:
			assert(origin != e.animals[0].pos)
		for plot in e.plots:
			assert(plot.growth >= 0 and plot.growth <= 1)
		for deer in e.animals:
			assert(deer.pos.length() < 48 and deer.pos.distance_to(w.SHRINE) > 9)
		assert(e.living == e.CAPACITY + e.births - e.hunts)
		assert(e.living >= e.REFUGE)
		if second in [9, 24, 39, 64, 100, 149]:
			print(second+1, "s ", [e.hunts,e.births,e.gathered,e.harvests], " ",
				w.society.regions.map(func(r): return r.settlement_level), " ",
				[w.society.wars,w.society.treaties,w.society.casualties])
	assert(e.hunts > 0 and e.births > 0 and e.gathered > 0 and e.harvests > 0)
	print("PASS ecology")
	quit()

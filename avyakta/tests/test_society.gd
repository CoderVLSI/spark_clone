extends SceneTree

func _init() -> void:
	var w = preload("res://sim/world.gd").new()
	w.setup(42)
	var s = w.society
	assert(s.regions.size() == 4)
	assert(s.regions[0].words == s.regions[1].words)
	assert(s.regions[0].territory == 3.0)
	# A camp cannot skip a missing discovery just because years have passed.
	var r: Dictionary = s.regions[0]
	s._time = 1000
	s._settle(0, w)
	assert(r.settlement_level == 0)
	for skill in ["Gathering", "Sowing", "Agriculture"]:
		r.discoveries.append(skill)
		s._settle(0, w)
		assert(r.settlement_level == r.discoveries.size())
	w.setup(42)
	w.advance(10)
	assert(s.regions[0].established and "Gathering" in s.regions[0].discoveries)
	w.advance(14)
	assert(s.regions[0].words != s.regions[1].words)
	assert(s.regions[0].culture != s.regions[1].culture)
	w.advance(16)
	assert(s.regions[0].drought)
	assert(s.regions[0].territory > 3.0)
	assert(w.observations()[0].country != "")
	w.advance(25)
	print("society at 65s: ", [s.migrations, s.wars, s.casualties, s.treaties])
	w.advance(43)
	assert(s.migrations > 0)
	assert(s.wars > 0 and s.treaties > 0)
	assert(s.casualties <= 2*s.wars)
	assert(s.casualties > 0)
	var total := 0
	for region in s.regions:
		total += int(region.population)
		if region.enemy >= 0:
			assert(s.regions[region.enemy].enemy >= 0)
	assert(total == w.agents.size())
	print("PASS society at 108s: ", [s.migrations, s.wars, s.casualties, s.treaties])
	w.setup(42)
	assert(s.migrations == 0 and s.casualties == 0 and s.wars == 0)
	quit()

extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var terrain := preload("res://visuals/bhuloka.gd").new()
	root.add_child(terrain)
	terrain.build()
	var library := {}
	for kind in ["cedar","rock","tree"]:
		library[kind] = load("res://assets/models/%s.glb"%kind)
	var groves := preload("res://visuals/groves.gd").new()
	terrain.add_child(groves)
	groves.setup(terrain,library,terrain.sites)
	var p:Vector2 = terrain.ports.front()
	var start := Time.get_ticks_usec()
	groves.refresh(p)
	print("First grove took %d microseconds"%(Time.get_ticks_usec()-start))
	var saved := groves._blocks.duplicate(true)
	var initial := groves.get_children()
	groves.refresh(p)
	assert(initial==groves.get_children())
	assert(saved.size()==25 and initial.size()==34)
	var count := 0
	for key in saved:
		for block in saved[key]:
			count += 1
			var q := Vector2(block.x,block.y)
			assert(q.distance_to(p)>22. and terrain.floor_at(q)>0.)
			assert(groves.resolve(q).distance_to(q)>block.z-.001)
	assert(count>0)
	assert(groves.resolve(p)==p)
	for site in terrain.sites:
		groves.refresh(site)
		assert(groves.get_child_count()==34 and groves.resolve(site)==site)
	groves.refresh(p)
	assert(saved==groves._blocks)
	print("PASS bounded tile streaming, repeatable obstacles, clearance and collision")
	quit()

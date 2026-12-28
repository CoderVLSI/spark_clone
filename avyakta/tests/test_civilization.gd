extends SceneTree
const World = preload("res://sim/world.gd")
const Archive = preload("res://sim/archive.gd")
const Island = preload("res://visuals/island.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var w := World.new()
	w.setup(108)
	var c = w.civilization
	assert(not c.enabled and c.road_factor(Vector2.ZERO)==1.)
	c.enabled = true
	w.minds.enabled = true
	w.geology.enabled = true
	w.disasters.enabled = true
	var a:Dictionary = w.agents[0]
	assert("yet to form" in c.observation(a).avatar)
	c.witness(w,a,"heal")
	assert("yet to form" not in c.observation(a).avatar)
	c.witness(w,a,"resurrect")
	assert("yet to form" not in c.observation(a).death)
	var child := a.duplicate(true)
	child.life+=1
	assert("yet to form" in c.observation(child).avatar)
	assert("yet to form" not in c.observation(a).avatar)
	c.setup(w)
	c.enabled = true
	w.advance(128.)
	print(c.summary(w))
	assert(c.exchanges>0 and c.changes>0)
	assert(c.summary(w).size()==4 and c.road_factor(c.JUNCTION)>1.)
	var city := false
	var crops := 0
	var beliefs := {}
	for resident in w.agents:
		beliefs[c.observation(resident).origins] = true
	print("Different origin beliefs ",beliefs.size())
	for t in c.towns:
		if t.city:
			city = true
			assert(t.houses>0 and t.temples and t.farms and t.roads)
			assert(not t.title.is_empty() and w.lineage.records.has(t.ruler))
		crops+=t.harvests
	assert(city and crops>0)
	var path := "user://towns-%s.save"%OS.get_process_id()
	assert(Archive.save(w,path))
	var copy := World.new()
	copy.setup(108)
	assert(Archive.restore(copy,path))
	assert(copy.civilization.towns==c.towns and copy.civilization.views==c.views)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var island := Island.new()
	root.add_child(island)
	island.assemble(copy)
	island.sync(copy,1.)
	assert(island.towns.structures.size()>0 and island.towns.roads.mesh!=null)
	if DisplayServer.get_name()!="headless":
		copy.advance(144.)
		island.sync(copy,1.)
		var cam := Camera3D.new()
		root.add_child(cam)
		cam.position = Vector3(1,83,68)
		cam.look_at(Vector3.ZERO)
		cam.fov = 55.
		for i in 4: await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://civilization.png")
	island.queue_free()
	await process_frame
	w.setup(108)
	w.configure("scripted")
	var clean = w.civilization
	clean.enabled = true
	clean.witness(w,w.agents[0],"teach")
	clean.tick(w)
	assert(clean.exchanges==0 and clean.revision==0 and clean.views[0].idea[3]==-1)
	print("PASS construction, food, cities, belief transmission, persistence and isolation")
	quit()

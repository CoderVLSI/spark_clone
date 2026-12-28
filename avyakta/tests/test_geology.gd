extends SceneTree

const World = preload("res://sim/world.gd")
const Archive = preload("res://sim/archive.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var w := World.new()
	w.setup(108)
	var g = w.geology
	assert(g.damage_rate(Vector2.ZERO)==0 and g.speed_factor(Vector2.ZERO)==1)
	g.enabled = true
	w.disasters.enabled = true
	assert(w.disasters.trigger(w,"volcano"))
	var center:Vector2 = w.disasters.center
	w.advance(5.9)
	assert(g.height(center)==0.)
	w.advance(.1)
	assert(g.cones.size()==1 and g.height(center)>3.)
	assert(g.speed_factor(center)<1. and g.height(w.avatar.SPAWN)==0.)
	w.advance(12.)
	assert(not w.disasters.kind and g.height(center)>3.)
	assert(w.disasters.trigger(w,"earthquake"))
	var fault:Vector2 = w.disasters.center
	w.advance(4.)
	assert(g.rifts.size()==1 and g.hazard_name(fault)=="rift")
	assert(g.damage_rate(fault)>0. and g.speed_factor(fault)<1.)
	w.advance(9.9)
	assert(g.channels.is_empty() and g.damage_rate(fault)>0.)
	var person:Dictionary = w.agents[0]
	person.pos = w.hazards[0]+Vector2.RIGHT
	person.destination = -1
	person.migration_target = null
	person.hp = 1.
	person.age = 2.
	person.war_wound = false
	w.advance(.1)
	assert(g.channels.size()==1 and g.floods==1 and g.departures>0)
	assert(person.destination>=0 and person.migration_target is Vector2)
	var source:Vector2 = g.channels[0][6]
	assert(g.hazard_name(source)=="current" and g.damage_rate(source)>0.)
	var original:PackedVector2Array = g.channels[0]
	var path := "user://geology-%d.save"%OS.get_process_id()
	assert(Archive.save(w,path))
	var twin := World.new()
	twin.setup(108)
	assert(Archive.restore(twin,path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	assert(twin.geology.hazard_name(source)=="current")
	w.advance(8.)
	twin.advance(8.)
	assert(Archive.snapshot(w)==Archive.snapshot(twin))
	assert(g.hazard_name(source)!="current" and g.speed_factor(source)<1.)
	# Three more floods return to the first spring and change its outlet.
	for i in 3:
		w.flooding = true
		g.tick(w)
		w.flooding = false
		g.tick(w)
	assert(g.channels.size()==3 and g.channels[0]!=original and g.old_beds[0]==original)
	assert(g.height(center)>3. and g.hazard_name(fault)=="rift")
	var island := preload("res://visuals/island.gd").new()
	root.add_child(island)
	island.assemble(w)
	island.sync(w,1.)
	var terrain = island.landscape_changes
	assert(terrain._stone.mesh and terrain._water.mesh)
	var tree
	for child in island.get_children():
		if child.scene_file_path.ends_with("/tree.glb") and Vector2(child.position.x,child.position.z).is_equal_approx(center):
			tree = child
	assert(tree!=null and is_equal_approx(tree.position.y,g.height(center)))
	var rock = terrain._stone.mesh
	terrain.sync(w)
	assert(terrain._stone.mesh==rock and is_equal_approx(tree.position.y,g.height(center)))
	if DisplayServer.get_name()!="headless":
		w.flooding = true
		g.tick(w)
		island.sync(w,1.)
		var camera := Camera3D.new()
		root.add_child(camera)
		camera.position = Vector3(18,86,71)
		camera.fov = 49.
		camera.look_at(Vector3.ZERO)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://geology.png")
		camera.queue_free()
	g.enabled = false
	assert(g.height(center)==0. and g.damage_rate(fault)==0. and g.speed_factor(source)==1.)
	island.queue_free()
	await process_frame
	print("PASS volcanic deposits, faults, river diversion, displacement, save and island meshes")
	quit()

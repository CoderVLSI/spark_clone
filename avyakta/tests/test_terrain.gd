extends SceneTree
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	if scene.opening.running: scene.opening.stop()
	scene.gemini._limit = 0
	scene.world.advance(66)
	scene._process(.1)
	assert(scene.island.deer.size() == 24)
	assert(scene.island.fields.size() == 8)
	for actor in [scene.island.people.front(),scene.island.deer.front()]:
		var skel = actor.find_children("*","Skeleton3D",true,false)
		assert(skel.size() and skel[0].get_bone_count()>5)
		assert(actor.get_meta("motion").has_animation("Walk"))
	scene.toggle_world()
	scene._process(.1)
	assert(scene.terrain.formed and scene.terrain.ports.size() == 4)
	scene.terrain.survey(scene.cam,Vector2.ONE,5.,scene.world)
	assert(scene.terrain.target == Vector2(8000,8000))
	scene.terrain.target = Vector2.ZERO
	scene._process(.1)
	for i in 3:
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://world%d.png"%i)
		if i == 0: scene.toggle_world()
		if i == 1: scene.follow(0)
		scene._process(.1)
	assert(scene.logbook and scene.details.visible)
	print("PASS 16km terrain, skeletons, farm, deer, observer")
	quit()

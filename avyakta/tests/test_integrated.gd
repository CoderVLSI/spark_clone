extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	if scene.opening.running:
		scene.opening.stop()
	scene.set_process(false)
	scene.gemini._limit = 0
	assert(scene.island.people.size() == 100)
	assert(scene.island.pools.size() == 3)
	scene.follow(3)
	var a = scene.world.agents[3]
	scene.gemini.decisions.emit([{"id":3,"life":1,"action":"rest","thought":"Here I can rest."}])
	assert(a.thought == "Here I can rest.")
	scene._process(0.01)
	assert("Here I can rest." in scene.info.text)
	a.age = a.lifespan
	scene._process(.11)
	assert(scene.world.agents[3].life == 2)
	assert("Life 2" in scene.info.text)
	assert(scene.cam.position.distance_to(scene.island.people[3].position) < 10)
	scene.view(1)
	scene.world.advance(21)
	scene._process(.1)
	assert(scene.island.fire_nodes.size() == 3)
	if DisplayServer.get_name() != "headless":
		scene.view(1)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://fires.png")
	scene.world.advance(12)
	scene._process(.1)
	assert(scene.world.flooding)
	assert(scene.island.fire_nodes.is_empty())
	assert(scene.info.visible)
	scene.stopped = true
	var now = scene.world.elapsed
	scene._process(.15)
	assert(now == scene.world.elapsed)
	print("PASS integrated simulation, AI signal, camera, flood, rebirth and pause")
	quit()

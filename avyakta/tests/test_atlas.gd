extends SceneTree
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	if scene.opening.running:
		scene.opening.stop()
	scene.gemini._limit = 0
	scene.world.advance(53)
	scene.view(1)
	scene._process(.1)
	assert(scene.island.buildings.size() == 12)
	var e := InputEventKey.new()
	e.keycode = KEY_M
	e.pressed = true
	scene._unhandled_input(e)
	assert(scene.atlas.visible)
	for i in 3:
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://society%d.png"%i)
		if i == 0:
			scene._unhandled_input(e)
		if i == 1:
			scene.follow(8)
			scene._process(.1)
	assert("Creation story" in scene.info.text)
	print("PASS atlas, settlements, age-specific creation stories")
	quit()

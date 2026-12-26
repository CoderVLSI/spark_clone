extends SceneTree
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	if scene.opening.running: scene.opening.stop()
	scene.gemini._limit = 0
	var w = scene.world
	w.advance(96)
	var best := -1
	var best_score := -1
	for a in w.agents:
		var score: int = a.parents.size()+int(a.teacher_key!="")+mini(3,a.children.size())
		if score>best_score:
			best_score = score
			best = a.id
		if not a.teacher_key.is_empty():
			assert(w.lineage.records.has(a.teacher_key))
			assert(w.lineage.records[a.teacher_key].tale==a.tale)
	assert(best_score >= 3)
	scene.follow(best)
	var key := InputEventKey.new()
	key.keycode = KEY_K
	key.pressed = true
	scene._unhandled_input(key)
	assert(scene.kin.visible and scene.kin.active==w.lineage._key(w.agents[best]))
	scene._process(.1)
	assert(w.elapsed==96)
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://kin-real.png")
		scene._unhandled_input(key)
		scene.show_lab(true)
		scene._process(.1)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://lab-real.png")
	else:
		var first: String = scene.kin.active
		key.keycode=KEY_TAB
		scene._unhandled_input(key)
		assert(scene.kin.active!=first)
		key.keycode=KEY_BACKSPACE
		scene._unhandled_input(key)
		assert(scene.kin.active==first)
	print("PASS kinship, teaching, previous lives and navigation")
	quit()

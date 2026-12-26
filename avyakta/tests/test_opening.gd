extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	var intro = scene.opening
	intro.begin(true)
	for i in 6:
		assert(intro.cue == i)
		assert(intro.voice.stream != null)
		assert(intro.duration > 2.0)
		scene._process(intro.duration*.5)
		assert(intro.subtitle.modulate.a > .9)
		assert(scene.world.elapsed == 0)
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://opening%d.png"%i)
		scene._process(intro.duration*.5+.01)
	assert(not intro.running and scene.hud.visible)
	scene._process(.11)
	assert(scene.world.elapsed > 0)
	scene.start_opening()
	await create_timer(.12).timeout
	var event := InputEventKey.new()
	event.keycode = KEY_SPACE
	event.pressed = true
	scene._unhandled_input(event)
	assert(not intro.running and not intro.music.playing and not intro.voice.playing)
	scene.queue_free()
	await process_frame
	await create_timer(.15).timeout
	print("PASS six cues, subtitles, reveal, handoff, replay and skip")
	quit()

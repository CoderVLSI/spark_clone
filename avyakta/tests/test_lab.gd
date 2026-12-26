extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var lab := preload("res://visuals/lab.gd").new()
	var world := preload("res://sim/world.gd").new()
	world.setup(108)
	lab.world = world
	root.add_child(lab)
	lab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	assert(lab._arm() == 1)
	assert(lab._window().is_empty())
	await process_frame
	for i in 4:
		world.allow_sharing = i < 2
		world.recall_sites = i % 2 == 1
		assert(lab._arm() == i+1)
	for t in 260:
		lab.samples.append({
			"second":t,"mean_hunger":.5+.19*sin(.05*t)+.07*sin(t*.31),
			"starving_fraction":.14+.07*sin(.062*t)+.054*sin(.42*t),
			"rebirths":t/3,"shares":t/4,"harvests":t*2,"hunts":t/10,
			"migrations":t/50,"tales":t/75
		})
		if t == 0:
			assert(lab._window().size() == 1)
			lab.queue_redraw()
			await process_frame
	var rows := lab._window()
	assert(rows.front().second == 79)
	assert(rows.back().second == 259)
	world.elapsed = 259
	world.allow_sharing = true
	world.deaths = {"age":24,"hunger":44,"fire":8,"flood":6,"war":4}
	world.recalled_births = 55
	world.shares = 64
	lab.message = "Arm 3 selected. Press Enter to begin a new trial with sharing and food recall disabled."
	lab.queue_redraw()
	await process_frame
	if "--lab-shot" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://lab-test.png")
	assert(world.elapsed == 259 and lab.samples.size()==260)
	print("PASS observatory arms, 180-second plot, zero and single samples, read-only display")
	quit()

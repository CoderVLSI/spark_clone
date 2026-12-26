extends SceneTree
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var s = load("res://main.tscn").instantiate()
	root.add_child(s)
	s.set_process(false)
	s.gemini._limit = 0
	if s.opening.running: s.opening.stop()
	s.world.advance(1.5)
	assert(s.history.size()==1)
	var saved = s.world
	var bytes := var_to_bytes(s.Archive.snapshot(saved))
	s.show_lab(true)
	s.lab_input(KEY_2)
	s.lab_input(KEY_ENTER)
	assert(s.world!=saved and s.home_world==saved)
	assert(s.world.recall_sites and s.world.allow_sharing)
	assert(s.history.is_empty())
	var seconds := 120 if "--shoot" in OS.get_cmdline_user_args() else 12
	s.world.advance(seconds)
	assert(s.history.size()==seconds and s.lab.samples.back().second==seconds)
	assert(var_to_bytes(s.Archive.snapshot(saved))==bytes)
	s.lab_input(KEY_SPACE)
	s._process(.12)
	assert(s.world.elapsed==seconds)
	var path: String = s.export_history()
	var f := FileAccess.open(path,FileAccess.READ)
	var header := f.get_csv_line()
	assert(header[0]=="seed" and header.has("recalled_births"))
	var first := f.get_csv_line()
	assert(first.slice(0,4)==PackedStringArray(["108","1","1","1"]))
	f.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://lab-real.png")
	s.lab_input(KEY_N)
	s.lab_input(KEY_3)
	s.lab_input(KEY_ENTER)
	assert(s.world.research_seed==109 and not s.world.recall_sites and not s.world.allow_sharing)
	s.lab_input(KEY_B)
	assert(s.world==saved and s.history.size()==1 and s.world.elapsed==1.5)
	assert(var_to_bytes(s.Archive.snapshot(saved))==bytes)
	s.show_lab(false)
	print("PASS controlled trials, CSV, frozen home, next seed, restore.")
	quit()

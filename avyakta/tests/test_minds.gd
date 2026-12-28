extends SceneTree
const World = preload("res://sim/world.gd")
const Archive = preload("res://sim/archive.gd")
const Inquiry = preload("res://visuals/inquiry.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var w := World.new()
	w.setup(108)
	var m = w.minds
	assert(not m.enabled and m.observation(w.agents[0]).is_empty())
	m.enabled = true
	var a:Dictionary = w.agents[0]
	var first:Dictionary = m.lives[0]
	var start:float = m.attachment(first)
	assert(m.contemplate(a)!="" and m.attachment(first)<start)
	a.pos = Vector2.ZERO
	a.hunger = .25
	a.action = "explore"
	a.hot = false
	w.elapsed = 48.
	m.tick(w)
	assert(first.state=="Dream" and not first.dream.is_empty() and m.act(w,a))
	assert(a.action=="rest")
	w.elapsed = 54.
	m.tick(w)
	assert(first.state=="Deep sleep" and m.contemplate(a)=="")
	a.hunger = .8
	m.act(w,a)
	assert(first.state=="Waking" and first.wake_change>0.)
	first.tendencies.skill = .75
	first.tendencies.kindness = .55
	w._remember(a,"Private life")
	a.hp = 0.
	w._live(a)
	var child:Dictionary = w.agents[0]
	var current:Dictionary = m.lives[0]
	assert(child.life==2 and child.memory.is_empty() and current.dream=="" and current.reflection=="")
	assert(current.tendencies.caution>0. and current.tendencies.skill>0. and current.tendencies.kindness>0.)
	assert(not str(m.observation(child)).contains("Private life"))
	w.setup(135)
	w.minds.enabled = true
	w.advance(3.)
	var path := "user://minds-%d.save"%OS.get_process_id()
	assert(Archive.save(w,path))
	var copy := World.new()
	copy.setup(135)
	assert(Archive.restore(copy,path))
	w.advance(1.5)
	copy.advance(1.5)
	assert(Archive.snapshot(copy)==Archive.snapshot(w))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var control := Inquiry.new()
	root.add_child(control)
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	control.restart(108)
	assert(control.rows.size()==4 and control.rows[0].attachment==0. and control.rows[2].attachment>0.)
	for other in control.worlds:
		assert(other.agents==control.worlds[0].agents and other.trees==control.worlds[0].trees)
		assert(other.trial.enabled and other.minds.enabled)
	control.paused = true
	control.advance(.1)
	assert(control.ticks==0)
	control.paused = false
	for i in 40: control.step()
	assert(control.rows.size()==20 and control.second==4)
	assert(control.rows[-4].attachment>0. and control.rows[-3].reflections>0 and control.rows[-1].reflections==0)
	assert(control.rows[-4].predictions>0 and control.rows[-2].dreams>0)
	var snapshot := control.rows.duplicate(true)
	var csv := control.export_csv()
	assert(FileAccess.file_exists(csv))
	assert(FileAccess.get_file_as_string(csv).strip_edges().split("\n").size()==21)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(csv))
	control.restart(108)
	for i in 40: control.step()
	assert(control.rows==snapshot)
	if DisplayServer.get_name()!="headless":
		for i in 160: control.step()
		control.choice = 1
		for id in 100:
			var m2 = control.worlds[1].minds.lives[id]
			if m2.count>0 and m2.wake_change!=null and m2.dream!="":
				control.slot = id
				break
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://inquiry.png")
	control.queue_free()
	print("PASS attachments, inquiry, sleep, awakening, rebirth tendencies, save, four-world replay and CSV")
	quit()

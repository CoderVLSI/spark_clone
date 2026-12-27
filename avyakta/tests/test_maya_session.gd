extends SceneTree
const Archive = preload("res://sim/archive.gd")
func _initialize() -> void:
	run.call_deferred()

func press(s, code: int) -> void:
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = code
	s._unhandled_input(key)

func run() -> void:
	var s = load("res://main.tscn").instantiate()
	root.add_child(s)
	s.set_process(false)
	s.gemini._limit = 0
	if s.opening.running: s.opening.stop()
	s.manifest()
	var home := var_to_bytes(Archive.snapshot(s.world))
	press(s,KEY_Y)
	assert(s.maya.visible and s.world.avatar.active and s.maya.study.completed==0)
	s._process(1.5)
	assert(s.maya.study.completed==1)
	press(s,KEY_SPACE)
	s._process(4.)
	assert(s.maya.study.completed==1)
	for i in 18: press(s,KEY_RIGHT)
	assert(s.maya.study.completed==19)
	var saved: Array = s.maya.study.rows.duplicate(true)
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://maya-real.png")
	press(s,KEY_H)
	var display:Dictionary = s.maya._display_frame()
	assert(display.arms[1].choice==s.maya.study.audit[-2][10])
	press(s,KEY_X)
	assert(s.maya.study.deaths==0 and s.maya.study.completed==19)
	assert(s.maya._display_frame().arms==display.arms or s.maya._display_frame().arms[1].choice==display.arms[1].choice)
	press(s,KEY_X)
	press(s,KEY_LEFT)
	press(s,KEY_RIGHT)
	assert(s.maya.study.rows==saved)
	press(s,KEY_ESCAPE)
	assert(not s.maya.visible and s.world.avatar.active and home==var_to_bytes(Archive.snapshot(s.world)))
	press(s,KEY_L)
	press(s,KEY_C)
	var island = s.world
	var state := var_to_bytes(Archive.snapshot(island))
	press(s,KEY_Y)
	press(s,KEY_N)
	assert(s.maya.study.completed==0)
	press(s,KEY_F)
	s._process(18.)
	assert(s.maya.study.completed==24)
	press(s,KEY_Y)
	assert(s.lab.visible and s.lab.inspecting and state==var_to_bytes(Archive.snapshot(s.world)))
	print("PASS real dashboard, playback, rewind, duty swap, return to avatar and frozen trial")
	quit()

extends SceneTree
func _initialize() -> void:
	run.call_deferred()

func key(s,code:int) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	s._unhandled_input(event)

func shot(name_:String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://"+name_+".png")

func run() -> void:
	var s = load("res://main.tscn").instantiate()
	root.add_child(s)
	s.set_process(false)
	s.gemini._limit = 0
	s.first_manifestation = true
	s.start_opening()
	key(s,KEY_SPACE)
	assert(s.world.avatar.active and s.pilgrim.display.visible and not s.controls.visible)
	assert(s.world.agents.size()==100)
	for i in 16:
		s._process(.1)
	await shot("embodied")
	key(s,KEY_V)
	assert(s.pilgrim.first_person and not s.pilgrim.model.visible)
	key(s,KEY_V)
	s.pilgrim.yaw = 2.48
	s.pilgrim.pitch = -.18
	s.world.avatar.pos = Vector2(8,11)
	s._process(.1)
	await shot("walk")
	key(s,KEY_SPACE)
	var hunger: float = s.world.avatar.hunger
	s._process(.1)
	assert(hunger==s.world.avatar.hunger)
	key(s,KEY_SPACE)
	key(s,KEY_G)
	assert(s.terrain.visible)
	s._process(.1)
	assert(hunger==s.world.avatar.hunger)
	key(s,KEY_P)
	assert(not s.world.avatar.active and not s.terrain.visible and s.controls.visible)
	key(s,KEY_P)
	assert(s.world.avatar.pos.is_equal_approx(Vector2(8,11)))
	key(s,KEY_L)
	assert(s.lab.visible and not s.world.avatar.active)
	var home = s.world
	key(s,KEY_C)
	assert(s.home_world==home and s.lab.inspecting and s.world.trial.policy=="adaptive")
	s.world.advance(7.3)
	assert(s.world.trial.minds.size()>90)
	await shot("cognition")
	key(s,KEY_J)
	assert(not s.lab.inspecting)
	key(s,KEY_L)
	key(s,KEY_P)
	assert(not s.world.avatar.active)
	key(s,KEY_L)
	key(s,KEY_B)
	assert(s.world==home and s.world.avatar.pos.is_equal_approx(Vector2(8,11)))
	print("PASS full avatar flow, first person, flight, observer return, cognitive trial isolation")
	quit()

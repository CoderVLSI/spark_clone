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

# Walk small steps through the same obstacle resolver used by the avatar.
func walk(trip,goal:Vector2) -> void:
	for i in 360:
		var delta:Vector2 = goal-trip.state.pos
		if delta.length()<.95: return
		trip.step(delta.normalized(),true,.05)
	print("Path blocked near ",trip.state.pos," approaching ",goal)
	assert(false)

func run() -> void:
	var s = load("res://main.tscn").instantiate()
	root.add_child(s)
	s.set_process(false)
	s.gemini._limit = 0
	s.manifest()
	key(s,KEY_C)
	key(s,KEY_B)
	var trip = s.passage
	var valley = trip.valley
	var j:Dictionary = trip.state
	assert(trip.active and not s.island.visible and j.palette==1)
	for i in 16: s._process(.1)
	await shot("valley")
	assert(valley.current.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD)
	key(s,KEY_Y)
	var saved_time:float = s.world.elapsed
	s._process(1.)
	assert(s.maya.visible and s.world.elapsed==saved_time)
	key(s,KEY_ESCAPE)
	assert(trip.active and not s.maya.visible)
	key(s,KEY_V)
	assert(not valley.model.visible)
	key(s,KEY_V)
	walk(trip,Vector2(-11,24))
	walk(trip,valley.OFFERINGS[0])
	key(s,KEY_SPACE)
	key(s,KEY_E)
	assert(j.taken.is_empty())
	key(s,KEY_SPACE)
	for i in 3:
		walk(trip,valley.OFFERINGS[i])
		key(s,KEY_E)
		key(s,KEY_E)
	assert(j.taken.size()==3)
	walk(trip,Vector2(-9,8))
	walk(trip,valley.CENTRE)
	s._process(.1)
	assert(trip.mode=="Swimming")
	walk(trip,Vector2(-9,8))
	key(s,KEY_E)
	assert(j.built and valley.bridge.visible)
	for i in 45:
		trip.step(Vector2.RIGHT,false,.11)
		assert(trip.mode!="Swimming")
	assert(j.pos.x>7)
	walk(trip,Vector2(19,8))
	walk(trip,Vector2(20,33))
	walk(trip,Vector2(34,32))
	walk(trip,valley.LAMPS[2])
	j.pos = Vector2(-10,11)
	trip.yaw = -1.27
	trip.pitch = -.14
	s._process(.1)
	await shot("bridge")
	walk(trip,Vector2(-17,8))
	walk(trip,Vector2(-27,-12))
	trip.yaw = 0
	trip.pitch = .16
	s._process(.1)
	await shot("sanctum")
	walk(trip,valley.LAMPS[0])
	j.pos = Vector2(42,-36)
	trip.step(Vector2.UP,false,.1)
	assert(trip.mode=="Hold Shift to climb")
	trip.step(Vector2.UP,true,.1)
	assert(j.pos.y< -36)
	walk(trip,trip.WATCH)
	for i in 40: s._process(.1)
	assert(j.pos==valley.SPAWN and j.strength==1. and j.built)
	j.pos = trip.WATCH
	for i in 3:
		key(s,KEY_F)
		for tick in 6: s._process(.1)
	assert(j.guard==0)
	walk(trip,valley.LAMPS[1])
	for lamp in valley.LAMPS:
		j.pos = lamp+Vector2.DOWN
		key(s,KEY_E)
	assert(j.lit.size()==3)
	# Let the mixer start the three sounds before simulating departure.
	await create_timer(.18).timeout
	s.world.society.regions[2].settlement_level=3
	s._process(.1)
	assert(valley.growth==3)
	j.pos = Vector2(34,36)
	trip.pitch = .05
	s._process(.1)
	await shot("fort")
	assert(s.Archive.save(s.world,"user://test-valley.save"))
	var fresh = load("res://sim/world.gd").new()
	fresh.setup(108)
	assert(s.Archive.restore(fresh,"user://test-valley.save"))
	assert(fresh.avatar.journey==j)
	key(s,KEY_B)
	assert(not trip.active and s.island.visible and s.cam.environment==null)
	key(s,KEY_B)
	await create_timer(.1).timeout
	valley.current.stop()
	await create_timer(.15).timeout
	key(s,KEY_P)
	assert(not trip.active and not s.world.avatar.active)
	s.queue_free()
	await create_timer(.12).timeout
	print("PASS Valley crossing, climb, swimming, guardian, three lamps, archive and return")
	quit()

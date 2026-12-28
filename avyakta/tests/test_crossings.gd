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
	s.manifest()
	var trip = s.expedition
	var t = s.terrain
	var a = s.world.avatar
	var pass_ = s.passage
	var j:Dictionary = trip.state
	# Go through the actual island movement limiter before handing off.
	a.pos = Vector2(0,46.4)
	s.pilgrim.yaw = PI
	s.pilgrim._step(s.world,Vector2.DOWN*.5)
	trip.shore.outside(s)
	assert(trip.active and not trip.flying and j.point.length()>46.5)
	assert(s.island.visible and not s.island.daylight.visible and t.sun.visible)
	assert(t.ground.is_visible_in_tree() and s.island.position.y>.7)
	trip.step(t,Vector2.DOWN,false,2.)
	trip.update(s,.05)
	assert(trip.mode=="Swimming")
	trip.step(t,Vector2.UP,false,2.5)
	trip.update(s,.05)
	assert(not trip.active and a.pos.length()>40 and a.pos.length()<=46.501)
	assert(s.pilgrim.yaw==PI and not t.visible and t.ground.is_visible_in_tree())
	key(s,KEY_Z)
	assert(trip.sail.active and j.zone=="boat")
	assert(trip.sail.surf.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD)
	await create_timer(.15).timeout
	for i in 15: trip.sail.steer(s,.1,0.,1.)
	assert(j.sail_speed>3. and j.point.y>77.)
	trip.sail.orbit = .7
	trip.update(s,0.)
	await shot("sailing")
	var path := "user://test-sailing-%d.save"%OS.get_process_id()
	var saved:Dictionary = j.duplicate(true)
	key(s,KEY_SPACE)
	s._process(.1)
	key(s,KEY_Z)
	assert(trip.sail.active and saved==j)
	key(s,KEY_SPACE)
	assert(s.Archive.save(s.world,path))
	s.withdraw()
	assert(s.Archive.restore(s.world,path))
	s.manifest(true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	j = trip.state
	assert(trip.sail.active and j.point==saved.point and j.sail_speed==saved.sail_speed)
	j.point = Vector2(0.,60.)
	trip.yaw = 0.
	trip.sail.steer(s,1.,0.,1.)
	assert(j.point.length()>=58. and trip.sail.stranded and j.sail_speed==0.)
	trip.update(s,0.)
	await shot("harbour")
	key(s,KEY_Z)
	assert(not trip.sail.active and trip.mode=="Swimming")
	j.point = t.valley_site+Vector2(-11,85)
	trip.yaw = 0.
	trip.step(t,Vector2.UP,true,.24)
	trip.update(s,0.)
	assert(pass_.active and not trip.active and pass_.state.pos.y>82.)
	assert(pass_.valley.position.y==t.VALLEY_BASE)
	assert(is_equal_approx(t.floor_at(t.valley_site+Vector2(0,84)),t.VALLEY_BASE+pass_.valley.height(Vector2(0,84))))
	pass_.step(Vector2.DOWN,true,.35)
	trip.shore.outside(s)
	assert(trip.active and not pass_.active and j.point.y>t.valley_site.y+84)
	assert(t.on_plateau(t.valley_site+pass_.state.pos))
	assert(pass_.valley.visible and not pass_.valley.model.visible)
	key(s,KEY_G)
	j.point = t.valley_site+Vector2(-10,72)
	j.height = t.VALLEY_BASE+51
	trip.pitch = -.64
	trip.update(s,0.)
	await shot("valley-air")
	j.point = t.valley_site+Vector2(-11,32)
	key(s,KEY_ENTER)
	assert(pass_.active and pass_.state.pos==Vector2(-11,32))
	key(s,KEY_G)
	assert(j.point==t.valley_site+Vector2(-11,32))
	j.point = t.ports[0]+Vector2(0,4)
	key(s,KEY_ENTER)
	key(s,KEY_T)
	assert(j.stories.has(1))
	for person in s.world.agents:
		person.hunger = .75
		person.food = 0
	for i in s.world.fruit.size(): s.world.fruit[i] = 3
	key(s,KEY_SPACE)
	key(s,KEY_E)
	assert(not j.has("parcel"))
	key(s,KEY_SPACE)
	key(s,KEY_E)
	assert(j.parcel.source==1 and j.pick==j.parcel.target)
	await shot("parcel")
	j.point = t.ports[j.pick-1]+Vector2(0,4)
	trip.update(s,0.)
	key(s,KEY_E)
	assert(j.parcel.is_empty() and j.deliveries==1)
	key(s,KEY_G)
	key(s,KEY_G)
	assert(not trip.active)
	s.world.agents[0].pos = a.pos
	key(s,KEY_R)
	assert(j.retellings==1)
	key(s,KEY_P)
	assert(not t.ground.is_visible_in_tree() and s.island.position==Vector3.ZERO)
	assert(s.island.daylight.is_visible_in_tree())
	s.queue_free()
	await create_timer(.18).timeout
	print("PASS island and plateau crossings, sailing, boat save, cargo, stories, witness restoration")
	quit()

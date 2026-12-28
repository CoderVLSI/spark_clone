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
	var body:Vector2 = s.world.avatar.pos
	var hunger:float = s.world.avatar.hunger
	key(s,KEY_M)
	assert(trip.active and trip.chart.visible and t.visible and not s.island.visible)
	var j:Dictionary = trip.state
	# Confirm floor queries match a real triangle on either side of a diagonal.
	var k:int = 76*(t.CELLS+1)+38
	var nw:Vector2 = Vector2(38,76)*t.SPACING-Vector2.ONE*t.HALF
	for shift in [Vector2(.75,.25),Vector2(.25,.75)]:
		var third:int = k+(1 if shift.x>shift.y else t.CELLS+1)
		var expected:float = .25*t.heights[k]+.25*t.heights[k+t.CELLS+2]+.5*t.heights[third]
		assert(is_equal_approx(t.floor_at(nw+shift*t.SPACING),expected))
	assert(is_finite(t.floor_at(Vector2(8000,8000))))
	key(s,KEY_2)
	await shot("travel-chart")
	key(s,KEY_X)
	assert(trip.guided and not trip.chart.visible)
	key(s,KEY_SPACE)
	var before:Vector2 = j.point
	s._process(.1)
	assert(j.point==before)
	key(s,KEY_SPACE)
	s._process(.1)
	assert(before!=j.point)
	key(s,KEY_X)
	assert(not trip.guided)
	key(s,KEY_ENTER)
	assert(not trip.flying)
	key(s,KEY_G)
	assert(trip.flying)
	j.point=Vector2(0,-2750)
	key(s,KEY_ENTER)
	assert(trip.mode=="Swimming")
	trip.step(t,Vector2.RIGHT,false,1.)
	assert(j.point.x>3.)
	for i in range(1,5):
		key(s,KEY_1+i)
		key(s,KEY_X)
		for frame in 160:
			if not trip.guided: break
			s._process(.15)
		assert(trip.active and not trip.flying and trip.nearby==i and i in j.visited)
		for tick in 11: s._process(.13)
		if i==1: await shot("amara")
		if i==3: await shot("soma")
		trip.step(t,Vector2.UP,false,1.65)
		key(s,KEY_T)
		assert(j.stories.has(i) and trip.speech.visible)
		if i==2: await shot("story-station")
		key(s,KEY_V)
		assert(not trip.wayside.model.visible)
		key(s,KEY_V)
		key(s,KEY_Y)
		var snapshot:Dictionary = j.duplicate(true)
		s._process(1.)
		key(s,KEY_ESCAPE)
		assert(j==snapshot and not s.maya.visible)
	assert(j.stories.size()==4 and s.world.avatar.hunger==hunger and s.world.avatar.pos==body)
	key(s,KEY_M)
	await shot("voyages")
	key(s,KEY_J)
	key(s,KEY_3)
	assert(trip.chart.journal and trip.chart.stories[2]==j.stories[2])
	await shot("regional-journal")
	key(s,KEY_M)
	var path := "user://regional-%d.save"%OS.get_process_id()
	assert(s.Archive.save(s.world,path))
	var point:Vector2 = j.point
	s.withdraw()
	assert(s.Archive.restore(s.world,path))
	s.manifest(true)
	assert(trip.active and not trip.flying and trip.state.point.is_equal_approx(point))
	assert(trip.state.stories.size()==4)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	# Resume in the air without starting a second guided trip.
	key(s,KEY_G)
	assert(trip.flying)
	assert(s.Archive.save(s.world,path))
	s.withdraw()
	assert(s.Archive.restore(s.world,path))
	s.manifest(true)
	assert(trip.flying and not trip.guided and trip.state.point.is_equal_approx(point))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	key(s,KEY_6)
	key(s,KEY_X)
	for frame in 180:
		if not trip.guided: break
		s._process(.15)
	assert(s.passage.active and not trip.active and not t.visible)
	assert(s.Archive.save(s.world,path))
	s.withdraw()
	assert(s.Archive.restore(s.world,path))
	s.manifest(true)
	assert(s.passage.active and not trip.active)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	key(s,KEY_G)
	assert(trip.active and trip.state.point==t.valley_site+s.passage.state.pos)
	key(s,KEY_1)
	key(s,KEY_X)
	for frame in 180:
		if not trip.guided: break
		s._process(.15)
	assert(not trip.active and s.island.visible and not s.passage.active and s.cam.environment==null)
	key(s,KEY_M)
	key(s,KEY_ESCAPE)
	assert(trip.active and not trip.chart.visible)
	key(s,KEY_L)
	assert(s.lab.visible and not trip.active and not s.world.avatar.active)
	print("PASS regional geometry, landings, swimming, chart, four stories, travel resumption, valley and home")
	quit()

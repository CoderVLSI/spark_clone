extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var world := preload("res://sim/world.gd").new()
	world.setup(108)
	var terrain := preload("res://visuals/bhuloka.gd").new()
	root.add_child(terrain)
	terrain.build()
	var page := preload("res://visuals/chart.gd").new()
	root.add_child(page)
	page.setup(terrain)
	assert(page._points.size()==6)
	assert(page._pos(Vector2.ZERO)==page.MAP.get_center())
	assert(page._pos(Vector2.ONE*terrain.HALF)==page.MAP.end)
	assert(page._heading(Vector2.UP)=="000°   N")
	assert(page._heading(Vector2.RIGHT)=="090°   E")
	assert(page._heading(Vector2.ONE)=="135°   SE")
	assert(page._heading(Vector2.ZERO)=="Here")
	var here := Vector2(-560,710)
	var old_rng:int = world._rng.state
	var texture := page._relief
	for i in 6:
		page.update_chart(world,here,PI/2.,i,[0,2,5],true)
		assert(page._relief==texture and page._selected==i)
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			if i==2: root.get_texture().get_image().save_png("user://regional-chart.png")
	assert(world._rng.state==old_rng)
	print("PASS regional chart, compass, all six destinations, cached relief and simulation isolation")
	quit()

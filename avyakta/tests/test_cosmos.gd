extends SceneTree
const Cosmos = preload("res://visuals/cosmos.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var sun := DirectionalLight3D.new()
	var env := Environment.new()
	var cosmos := Cosmos.new()
	root.add_child(cosmos)
	root.add_child(sun)
	cosmos.setup(sun,env)
	assert(cosmos.phase=="Dawn" and cosmos.sun_dir.z<-.7)
	var dawn := cosmos.sun_dir
	var energy := sun.light_energy
	var seasons := {}
	var moons := {}
	var phases := {}
	var weather := {}
	for i in range(0,5760,24):
		cosmos.sync(i)
		seasons[cosmos.season]=true
		phases[cosmos.phase]=true
		moons[cosmos.moon_phase]=true
		weather[cosmos.weather]=true
		assert(sun.basis.is_finite() and is_equal_approx(sun.basis.determinant(),1.))
		assert(sun.light_energy>0. and env.ambient_light_energy>.3)
	assert(seasons.size()==6 and moons.size()==8 and phases.size()==4 and weather.size()==4)
	cosmos.sync(532.)
	assert(cosmos.eclipse and cosmos.sun_dir.is_equal_approx(cosmos.moon_dir))
	cosmos.sync(580.)
	assert(not cosmos.eclipse)
	cosmos.sync(0.)
	assert(cosmos.sun_dir==dawn and sun.light_energy==energy)
	if DisplayServer.get_name()!="headless":
		var cam := Camera3D.new()
		root.add_child(cam)
		cam.environment = env
		cam.rotation.x = .24
		for t in [0,50,163,532]:
			cosmos.sync(t)
			if t==532:
				cam.look_at(cosmos.sun_dir)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://sky%d.png"%t)
	print("PASS sky daylight, seasons, lunar phases, eclipse, weather and clock rewind")
	quit()

extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var boat := preload("res://visuals/boat.gd").new()
	root.add_child(boat)
	boat.setup()
	boat.setup()
	assert(boat.oars.size()==2 and not boat.wake.visible)
	boat.position = Vector3(39.,0.,-42.)
	boat.rotation.y = .49
	var expected := boat.to_global(boat.FEET)
	boat.animate(12.,11.,.74)
	assert(boat.wake.visible and boat.hull.to_global(boat.FEET).is_equal_approx(expected))
	var before := boat.rig.global_transform
	boat.animate(15.,11.,-.75)
	assert(not boat.rig.global_transform.is_equal_approx(before))
	boat.animate(12.,11.,.74)
	assert(boat.rig.global_transform.is_equal_approx(before))
	if DisplayServer.get_name()!="headless":
		boat.rotation.y = 0.
		var water := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(200,200)
		water.mesh = plane
		var material := ShaderMaterial.new()
		material.shader = preload("res://visuals/sea.gdshader")
		water.material_override = material
		root.add_child(water)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-36,34,0)
		root.add_child(sun)
		var cam := Camera3D.new()
		root.add_child(cam)
		cam.fov = 44
		cam.position = boat.position+Vector3(0,4,9)
		cam.look_at(boat.position+Vector3.UP*2.)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://boat-test.png")
	print("PASS boat, rig animation, wake, pivot and rewind")
	quit()

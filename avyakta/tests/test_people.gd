extends SceneTree
const Living = preload("res://visuals/living.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var living := Living.new()
	var actors := []
	for name_ in ["human","human_braid","human_wrap"]:
		var path := "res://assets/models/%s.glb"%name_
		var actor: Node3D = load(path).instantiate()
		root.add_child(actor)
		actors.append(actor)
		living.setup(actor,actors.size())
		assert(actor.get_meta("head_bone")>=0)
		for tag in ["Skin","Locks","Mantle","Attire"]:
			assert(actor.get_meta(tag) is StandardMaterial3D)
		var player: AnimationPlayer = actor.get_meta("motion")
		assert(player.has_animation("Idle") and player.has_animation("Walk"))
		var skeleton: Skeleton3D = actor.get_meta("skeleton")
		var head: int = actor.get_meta("head_bone")
		living.update(actor,{"age":2.,"lifespan":100.},.1,true)
		assert(skeleton.get_bone_pose_scale(head).x>1.2)
		var young: Color = actor.get_meta("Locks").albedo_color
		living.update(actor,{"age":99.,"lifespan":100.},.1,false)
		assert(skeleton.get_bone_pose_scale(head).is_equal_approx(Vector3.ONE))
		assert(actor.get_meta("Locks").albedo_color.get_luminance()>young.get_luminance())
		assert(player.current_animation=="Idle")
	assert(actors[0].get_meta("Skin")!=actors[1].get_meta("Skin"))
	if DisplayServer.get_name()!="headless" and "--showcase" in OS.get_cmdline_user_args():
		var cam := Camera3D.new()
		root.add_child(cam)
		cam.fov = 27
		cam.position = Vector3(0,1.60,2.16)
		cam.look_at(Vector3(0,1.405,0))
		cam.environment = Environment.new()
		cam.environment.background_mode = Environment.BG_COLOR
		cam.environment.background_color = Color("113641")
		cam.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		cam.environment.ambient_light_color = Color("ffeed8")
		cam.environment.ambient_light_energy = .6
		for i in 2:
			var light := DirectionalLight3D.new()
			root.add_child(light)
			light.rotation_degrees = Vector3(-30,-32 if i==0 else 132,0)
			light.light_color = Color("fff3de") if i==0 else Color("ffcb86")
			light.light_energy = .85 if i==0 else 1.5
			light.shadow_enabled = true
		for i in actors.size():
			var actor: Node3D = actors[i]
			actor.position.x = (i-1)*.575
			actor.rotation.y = (1-i)*.27
			living.update(actor,{"age":[48,27,93][i],"lifespan":100.},.1,false)
			actor.get_meta("motion").seek(.42,true)
			actor.get_meta("motion").pause()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://people06.png")
	print("PASS three humanoid rigs, animations, age profiles and clothing")
	quit()

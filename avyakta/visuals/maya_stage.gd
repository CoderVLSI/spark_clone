extends SubViewport
## A private, deterministic reenactment of an already completed round.
## No hidden route probabilities or experiment RNG enter the renderer.
const Study = preload("res://sim/maya.gd")
const ACTOR = preload("res://assets/models/human.glb")
const TREE = preload("res://assets/models/tree.glb")
const TEMPLE = preload("res://assets/models/shrine.glb")
const LOTUS = preload("res://assets/models/lotus.glb")
const GOLD := Color("f8b847")
const TEAL := Color("068d8e")
const ROSE := Color("cd3f51")
const CLAY := Color("9d502e")
const ROCK := Color("714333")
const RICE := Color("ffe6a8")
const ROUTE := [ROSE,TEAL]
var people := []
var cargo := []
var trays := []
var embers := []
var witness:Node3D
var living := preload("res://visuals/living.gd").new()
var paints := {}

func _init() -> void:
	own_world_3d = true
	size = Vector2i(1296,409)
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	msaa_3d = Viewport.MSAA_2X

func _paint(tint:Color) -> StandardMaterial3D:
	if not paints.has(tint):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = tint
		paint.roughness = .86
		paints[tint] = paint
	return paints[tint]

func _shape(geometry:Mesh,p:Vector3,tint:Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = geometry
	part.material_override = _paint(tint)
	part.position = p
	add_child(part)
	return part

func _block(p:Vector3,extent:Vector3,tint:Color) -> MeshInstance3D:
	var block := BoxMesh.new()
	block.size = extent
	return _shape(block,p,tint)

func _drum(p:Vector3,r:float,h:float,tint:Color,taper:=1.) -> MeshInstance3D:
	var drum := CylinderMesh.new()
	drum.height = h
	drum.radial_segments = 12
	drum.top_radius = r*taper
	drum.bottom_radius = r
	return _shape(drum,p,tint)

func _orb(p:Vector3,r:float,tint:Color) -> MeshInstance3D:
	var ball := SphereMesh.new()
	ball.height = 2*r
	ball.radius = r
	ball.radial_segments = 8
	ball.rings = 4
	return _shape(ball,p,tint)

func _object(asset:PackedScene,p:Vector3,magnitude:=1.,angle:=0.) -> Node3D:
	var model:Node3D = asset.instantiate()
	model.position = p
	model.scale = Vector3.ONE*magnitude
	model.rotation.y = angle
	add_child(model)
	for part in model.find_children("*","MeshInstance3D",true,false):
		for surface in part.mesh.get_surface_count():
			var paint = part.mesh.surface_get_material(surface).duplicate()
			paint.vertex_color_use_as_albedo = true
			part.set_surface_override_material(surface,paint)
	return model

func _actor(id:int,p:Vector3,tint:Color) -> Node3D:
	var actor := _object(ACTOR,p)
	living.setup(actor,id)
	actor.get_meta("Attire").albedo_color = tint
	actor.get_meta("Mantle").albedo_color = RICE if id else GOLD
	var player:AnimationPlayer = actor.get_meta("motion")
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	return actor

func _pose(actor:Node3D,walking:bool,elapsed:float) -> void:
	var player:AnimationPlayer = actor.get_meta("motion")
	var clip := &"Walk" if walking else &"Idle"
	if player.current_animation!=clip: player.play(clip)
	player.seek(fposmod(elapsed,player.current_animation_length),true)

func _lighting() -> void:
	var camera := Camera3D.new()
	add_child(camera)
	camera.fov = 27
	camera.position = Vector3(0,4.9,11.5)
	camera.look_at(Vector3(0,1.3,0))
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky := ShaderMaterial.new()
	sky.shader = preload("res://visuals/dawn.gdshader")
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("f6e8ef")
	env.ambient_light_energy = .55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_sky_affect = 0.
	env.fog_density = .003
	env.fog_light_color = Color("c1b3db")
	camera.environment = env
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffe7c5")
	sun.light_energy = .66
	sun.rotation_degrees = Vector3(-54,12,0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 31.
	add_child(sun)

func _court() -> void:
	_block(Vector3(0,-.34,-2),Vector3(52,.55,40),Color("88ab55"))
	_block(Vector3(0,-.16,2.6),Vector3(19,.29,4.4),Color("d79b54"))
	_object(TEMPLE,Vector3(0,-.05,-12),.54)
	for s in [-1,1]:
		for i in 8:
			var distance:float = (5.7+(i%3)*3.1)*s
			_object(TREE,Vector3(distance,-.08,-2.8-i*1.8),.55+.12*(i%4),i*2.33)
		_object(TREE,Vector3(s*8.6,0,1.3),.85,1.7*s)
		_block(Vector3(4.8*s,-.035,-7),Vector3(9.6,.07,1.9),Color("cf9151"))
		for i in 10:
			var p := Vector3(s*(5.+.33*i),0,2.1+.55*sin(i*2.4))
			_object(LOTUS,p,.25+fmod(i*1.37,.3),i)
			_drum(Vector3(s*(4.9+.32*i),.15,-.9),.21,.4,CLAY)
	for layer in 3:
		_drum(Vector3(0,.008+layer*.065,2.38),1.24-.12*layer,.07,[CLAY,GOLD,Color("246863")][layer])
	witness = _actor(0,Vector3(0,.18,2.38),Color("562a78"))
	witness.rotation.y = PI

func _banner(x:float,tint:Color,tag:String) -> void:
	_drum(Vector3(x,.17,.35),.42,.34,CLAY,.87)
	_drum(Vector3(x,.38,.35),.38,.09,GOLD)
	_drum(Vector3(x,1.96,.35),.048,3.2,ROCK)
	_orb(Vector3(x,3.61,.35),.13,GOLD)
	_block(Vector3(x,3.37,.35),Vector3(1.27,.066,.065),GOLD)
	_block(Vector3(x,2.68,.39),Vector3(1.04,1.35,.04),GOLD)
	_block(Vector3(x,2.71,.42),Vector3(.94,1.19,.05),tint)
	_block(Vector3(x,2.05,.46),Vector3(.37,.37,.038),GOLD).rotation.z = PI/4
	var letter := Label3D.new()
	letter.text = tag
	letter.font_size = 116
	letter.pixel_size = .0063
	letter.outline_size = 0
	letter.modulate = RICE
	letter.position = Vector3(x,2.72,.47)
	add_child(letter)

func _route(i:int) -> void:
	var side := -1. if i==0 else 1.
	var x := side*3.55
	_banner(side*5.36,ROUTE[i],"A" if i==0 else "B")
	_block(Vector3(x,-.04,-3.),Vector3(2.56,.075,8.95),Color("e6be81"))
	for edge in [-1,1]:
		_block(Vector3(x+1.17*edge,.004,-3.),Vector3(.093,.035,8.95),ROUTE[i])
		for j in 4:
			var p := Vector3(x+1.19*edge,.015,-.69-j*1.8)
			_drum(p+Vector3.UP*.19,.135,.38,ROCK,.7)
			_drum(p+Vector3.UP*.42,.19,.12,GOLD,1.25)
			_orb(p+Vector3.UP*.56,.115,Color("ffdf73"))
	for j in 4:
		_drum(Vector3(x,.01,-.85-1.8*j),.31,.025,Color("cf9257"))
	_drum(Vector3(x,.24,1.18),.54,.5,CLAY,.73)
	_drum(Vector3(x,.53,1.18),.5,.13,GOLD,1.28)
	_drum(Vector3(x,.62,1.18),.69,.082,ROUTE[i])
	people.append(_actor(i+1,Vector3(x,.02,0),ROUTE[i]))
	trays.append(_drum(Vector3.ZERO,.38,.10,CLAY,1.35))
	var batch := []
	for j in 3:
		var fruit := _orb(Vector3.ZERO,.158,Color("ff9a1e"))
		var stem := _orb(Vector3.ZERO,.077,Color("38945b"))
		stem.reparent(fruit,false)
		stem.position = Vector3(.05,.157,0)
		stem.scale = Vector3(1.18,.44,.6)
		stem.rotation.z = .6
		batch.append(fruit)
	cargo.append(batch)
	var sparks := []
	for j in 21:
		var shard := _orb(Vector3.ZERO,.08,[Color("fa4723"),GOLD,RICE][j%3])
		sparks.append(shard)
	embers.append(sparks)

func _ready() -> void:
	_lighting()
	_court()
	_route(0)
	_route(1)

func render(study,progress:float) -> void:
	# Seek rather than integrate to give rewind the same pose every time.
	var phase := clampf(progress,0,1)
	var active:bool = study.completed>0
	var row:Array = study.rows.back() if active else []
	var walking := phase<.59 and active
	var stride := minf(1.,phase/.59) if active else 1.
	var drop := smoothstep(.55,.89,phase)
	var time:float = (study.completed+phase)*1.5
	_pose(witness,false,time)
	for i in 2:
		var suffix := "a" if i==0 else "b"
		var lost:bool = active and bool(row[Study.HEAD.find("loss_"+suffix)])
		var died:bool = active and bool(row[Study.HEAD.find("death_"+suffix)])
		var actor:Node3D = people[i]
		var x := (-1. if i==0 else 1.)*3.55
		actor.position = Vector3(x,.02,lerpf(-2.25,.08,stride))
		actor.visible = not died or drop<.4
		_pose(actor,walking,phase*2.3 if walking else time)
		trays[i].position = actor.position+Vector3.UP*1.88
		trays[i].visible = active and actor.visible
		var count := 3 if study.rich==("A" if i==0 else "B") else 2
		for j in 3:
			var point:Node3D = cargo[i][j]
			point.visible = active and j<count and (not died or drop<.4)
			var start := actor.position+Vector3((j-(count-1)*.5)*.314,2.072,0)
			var final := Vector3(x+(j-(count-1)*.5)*.31,.824,1.2+.09*(j%2))
			if lost:
				final = Vector3(x+(.81+.31*j)*(1 if i else -1),.154,.7+.28*j)
			point.position = start.lerp(final,drop)+Vector3.UP*(1.9*drop*(1.-drop))
			point.rotation.x = drop*3.1 if lost else 0.
		for j in embers[i].size():
			var spark:Node3D = embers[i][j]
			spark.visible = died and drop>.01
			if not spark.visible: continue
			var r := .28+.36*absf(sin(j))
			var angle:float = j*2.4+drop*1.4
			var rise := fposmod(phase*3.3+j*.66,1.)
			spark.position = actor.position+Vector3(cos(angle)*r,rise*rise*2.19+.15,sin(angle)*r)
			spark.scale = Vector3(1,3.8,1)*(1.18-rise)
	render_target_update_mode = SubViewport.UPDATE_ONCE

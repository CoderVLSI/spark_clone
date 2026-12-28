extends Node3D
## The Mandakini valley is a separate, walkable pilgrimage landscape.
## All geometry uses one height function including the collision surface.
const SPAWN := Vector2(-11,40)
const SANCTUM := Vector2(-27,-29)
const CAVE := Vector2(42,-45)
const FORT := Vector2(34,19)
const CENTRE := Vector2(0,8)
const FALL := Vector2(0,-62)
const OFFERINGS := [Vector2(-14,21),Vector2(-23,8),Vector2(-15,-6),Vector2(-29,27),Vector2(19,16),Vector2(30,-9)]
const LAMPS := [Vector2(-27,-18),Vector2(42,-51),Vector2(35,15)]
var library := {}
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var obstacles := []
var env := Environment.new()
var sky := preload("res://visuals/cosmos.gd").new()
var living := preload("res://visuals/living.gd").new()
var bridge: Node3D
var bell := AudioStreamPlayer.new()
var current := AudioStreamPlayer3D.new()
var growth := 0
var lights := []
var pickups := []
var inhabitants := []
var animals := []
var water := ShaderMaterial.new()
var waterfall := ShaderMaterial.new()
var guardian := Node3D.new()
var effect := MeshInstance3D.new()
var pulse := 0.
var pulse_at := Vector3.ZERO
var model := preload("res://visuals/avatar.gd").new()

func _init() -> void:
	noise.seed = 2131
	noise.frequency = .043
	noise.fractal_octaves = 4
	rng.seed = 424

func river(z:float) -> float:
	return 8.*sin((z-8.)*.088)*smoothstep(3.,28.,absf(z-8.)) * smoothstep(-61.,-38.,z)

func path(z:float) -> float:
	return -11.-16.*smoothstep(-18.,11.,-z)

func height(p:Vector2) -> float:
	var n := noise.get_noise_2dv(p)
	var side := absf(p.x-river(p.y))
	var bank := smoothstep(3.,8.6,side)
	var basin := 1.46+n*1.9 + .5*sin(p.y*.15+p.x*.09)
	var flat := minf(p.distance_to(SANCTUM),p.distance_to(FORT))
	basin = lerpf(1.5,basin,smoothstep(10.,17.,flat))
	basin = lerpf(1.5,basin,smoothstep(1.8,6.,absf(p.y-8.)))
	var west := 11.*smoothstep(39.,68.,-p.x)
	var east := 17.*smoothstep(48.,69.,p.x)
	var bluff := smoothstep(-28.,-44.,p.y)*smoothstep(14.,38.,p.x)*9.
	var cliff := (27.+n*12.)*smoothstep(60.,68.,-p.y)
	return lerpf(-2.65+n,basin,bank)+west+east+bluff+cliff+smoothstep(54.,79.,p.y)*8.

func surface(p:Vector2, built:bool) -> float:
	if built and absf(p.x)<=9.18 and absf(p.y-8.)<=1.88:
		return 1.5+.86*(1.-pow(p.x/9.,2))
	return height(p)

func pos(p:Vector2,up:=0.) -> Vector3:
	return Vector3(p.x,height(p)+up,p.y)

func place(kind:String, p:Vector3, s:=1., angle:=0.) -> Node3D:
	var o:Node3D = library[kind].instantiate()
	for m in o.find_children("*","MeshInstance3D",true,false):
		for j in m.mesh.get_surface_count():
			m.mesh.surface_get_material(j).vertex_color_use_as_albedo = true
	add_child(o)
	o.position = p
	o.scale *= s
	o.rotation.y = angle
	return o

func landmark(kind:String,p:Vector2,s:float,angle:float,radius:float,up:=0.) -> Node3D:
	if radius>0.: obstacles.append(Vector3(p.x,p.y,radius))
	return place(kind,pos(p,up),s,angle)

func mesh_node(mesh:Mesh,mat:Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	add_child(node)
	return node

func stone(p:Vector3,w:Vector3) -> void:
	var o := place("rock",p,1.,rng.randf()*TAU)
	o.scale = w

func build(island) -> void:
	library = island.library.duplicate()
	for kind in ["cedar","torana","footbridge","rampart","diya"]:
		library[kind] = load("res://assets/models/%s.glb"%kind)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 105.
	add_child(sun)
	env.fog_enabled = true
	env.fog_density = .0031
	add_child(sky)
	sky.setup(sun,env)
	_landscape()
	_stream()
	_ambience()
	_buildings()
	_forest()
	_animals()
	_guardian()
	add_child(model)
	model.setup(self)

func _landscape() -> void:
	var surface_tool := SurfaceTool.new()
	surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stride := 185
	for z in range(-86,87):
		for x in range(-92,93):
			var p := Vector2(x,z)
			var h := height(p)
			var dx := absf(x-river(z))
			var n := noise.get_noise_2d(x+52,z+101)
			var tint := Color("447249").lerp(Color("abc852"),.55+.46*n)
			var road := minf(absf(x-path(z)),absf(z-8.) if x>=-19 and x<34 else INF)
			tint = tint.lerp(Color("d2a571"),1.-smoothstep(1.65,2.48,road+n))
			if dx<8: tint = Color("bdad83").lerp(Color("6d7457"),.35+n*.4)
			if h>4.: tint = tint.lerp(Color("636354"),smoothstep(4.,13.,h))
			if z< -60: tint = Color("48515a").lerp(Color("797078"),.45+n*.4)
			var normal := Vector3(height(p-Vector2.RIGHT)-height(p+Vector2.RIGHT),2.,height(p-Vector2.DOWN)-height(p+Vector2.DOWN)).normalized()
			surface_tool.set_normal(normal)
			surface_tool.set_color(tint.srgb_to_linear())
			surface_tool.add_vertex(Vector3(x,h,z))
			if x> -92 and z> -86:
				var i := (z+86)*stride+x+92
				for id in [i-stride-1,i-stride,i,i-stride-1,i,i-1]:
					surface_tool.add_index(id)
	var earth := ShaderMaterial.new()
	earth.shader = preload("res://visuals/valley_ground.gdshader")
	mesh_node(surface_tool.commit(),earth)
	_peaks()
	_meadow()

func _peaks() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in 92:
		var a := i*TAU/92.
		var distance := rng.randf_range(147.,340.)
		var center := Vector3(sin(a)*distance,-13.,cos(a)*distance)
		var high := distance*rng.randf_range(.24,.6)
		var radius := distance*.34
		var previous := []
		for k in 10:
			var t := k/9.
			var ring := []
			for j in 19:
				var b := TAU*j/19.
				var r := radius*pow(1.-t,.83)*(1.+sin(5*b+.4*k)*.16+rng.randf_range(-.17,.17))
				var y := high*(t+sin(PI*t)*rng.randf_range(-.09,.09))
				ring.append(center+Vector3(cos(b)*r+.33*t*radius,y,sin(b)*r))
			if k>0:
				for j in 19:
					var l := (j+1)%19
					for tri in [[previous[j],ring[l],ring[j]],[previous[j],previous[l],ring[l]]]:
						var n:Vector3 = (tri[2]-tri[0]).cross(tri[1]-tri[0]).normalized()
						if n.is_zero_approx(): continue
						var col := Color("384456").lerp(Color("8e8392"),t*.84)
						if t>.57 and n.y>.35+rng.randf()*.4: col = Color("f2e6e4")
						st.set_color(col)
						for point in tri: st.add_vertex(point)
			previous = ring
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh_node(st.commit(),mat)

func _meadow() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6400:
		var p := Vector2(rng.randf_range(-65,65),rng.randf_range(-57,61))
		if absf(p.x-river(p.y))<7.5 or absf(p.x-path(p.y))<2. or absf(p.y-8.)<2: continue
		var base := pos(p,-.075)
		var color := Color("4f8e4b").lerp(Color("d9d960"),rng.randf())
		for j in 4:
			var d := Vector2.from_angle(j*2.4+rng.randf()*.65)
			var tip := base+Vector3(.24*d.x,rng.randf_range(.22,.63),.24*d.y)
			var w := Vector3(-d.y,0,d.x)*.058
			st.set_normal(Vector3.UP)
			st.set_color(color)
			for v in [base-w,tip,base+w]: st.add_vertex(v)
			if j==0 and i%8==0:
				st.set_color(Color("fff69d") if i%3 else Color("ff8650"))
				for v in [tip-w*2,tip+Vector3.UP*.16,tip+w*2]: st.add_vertex(v)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh_node(st.commit(),mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _stream() -> void:
	water.shader = preload("res://visuals/stream.gdshader")
	waterfall.shader = water.shader
	waterfall.set_shader_parameter("falling",true)
	var plane := PlaneMesh.new()
	plane.size = Vector2(58.,149.)
	plane.subdivide_width = 56
	plane.subdivide_depth = 145
	mesh_node(plane,water).position.z = 10.
	for i in 9:
		var ribbon := BoxMesh.new()
		var h := 23.+rng.randf_range(-1.,3.)
		ribbon.size = Vector3(1.22,h+2.,.68)
		var flow := mesh_node(ribbon,waterfall)
		flow.position = Vector3(i-4.,h*.5-1.,-62.+rng.randf()*.76)
		flow.rotation.x = -.11
	for side in [-1.,1.]:
		for j in 6:
			stone(Vector3(side*(6.+rng.randf()*3.),j*3.8,-64.),Vector3(4.,7.,4.))
	var mist := CPUParticles3D.new()
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	mist.emission_box_extents = Vector3(5.,.3,1.1)
	mist.amount = 75
	mist.lifetime = 1.6
	mist.preprocess = 1.
	mist.gravity = Vector3(0,1.9,1.5)
	mist.initial_velocity_min = .6
	mist.initial_velocity_max = 2.6
	mist.direction = Vector3.UP
	var bead := SphereMesh.new()
	bead.radial_segments = 6
	bead.rings = 3
	var foam := StandardMaterial3D.new()
	foam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	foam.vertex_color_use_as_albedo = true
	bead.material = foam
	mist.mesh = bead
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color("defffeb0"),Color("beeeff00")])
	mist.color_ramp = ramp
	add_child(mist)
	mist.position = Vector3(0,0,-60.)

func _gate(p:Vector2) -> void:
	landmark("torana",p,1.,0.,0.,-.28)
	for side in [-1.,1.]:
		obstacles.append(Vector3(p.x+side*3.75,p.y,1.24))
		landmark("diya",p+Vector2(side*2.8,1.8),.87,0.,.44)

func _buildings() -> void:
	_gate(Vector2(-11,29))
	landmark("shrine",SANCTUM,1.,0.,6.8)
	bridge = place("footbridge",Vector3(0,1.5,8))
	for side in [-1.,1.]:
		for k in 2:
			landmark("diya",Vector2(side*9.,6.+4*k),.74,0.,.39)
	for p in [Vector2(-38,-16),Vector2(-42,-7),Vector2(-33,1),Vector2(-36,16),Vector2(-34,24),Vector2(27,16),Vector2(41,17)]:
		landmark("hut",p,1.08,-.7 if p.x>0 else 1.1,2.1,-.12)
	_gate(FORT+Vector2(0,9))
	landmark("hall",FORT+Vector2(0,-9),.81,0.,2.7)
	for side in [-1.,1.]:
		landmark("watchtower",FORT+Vector2(side*11.,8),1.,0.,1.8)
		for z in [9.,-10.]:
			var wall := FORT+Vector2(7.*side,z)
			landmark("rampart",wall,1.,0.,0.)
			for i in range(-3,4):
				obstacles.append(Vector3(wall.x+i,wall.y,1.13))
		for z in [-6.,1.]:
			var wall := FORT+Vector2(11.*side,z)
			landmark("rampart",wall,1.,PI/2.,0.)
			for i in range(-3,4):
				obstacles.append(Vector3(wall.x,wall.y+i,1.13))
	for i in 6:
		var p := CAVE+Vector2(0,3.-i*2.4)
		for side in [-1.,1.]:
			var q := p+Vector2(side*5.,0)
			stone(pos(q),Vector3(3.5,6.,4.))
			obstacles.append(Vector3(q.x,q.y,3.5))
		stone(pos(p,5.5),Vector3(7.4,3.1,6.))
	stone(pos(CAVE+Vector2(0,-12)),Vector3(6.,6.,3.))
	obstacles.append(Vector3(42,-57,3.6))
	for p in LAMPS:
		var lamp := landmark("diya",p,1.24,0.,.65)
		var glow := OmniLight3D.new()
		glow.light_color = Color("ffbc49")
		glow.light_energy = 4.
		glow.omni_range = 8.
		glow.position.y = 2.
		lamp.add_child(glow)
		var crown := place("lotus",pos(p,2.55),.75)
		crown.reparent(glow)
		lights.append(glow)
	for p in OFFERINGS:
		var pile := Node3D.new()
		add_child(pile)
		pile.position = pos(p,.2)
		var bark := StandardMaterial3D.new()
		bark.albedo_color = Color("91562e")
		for j in 3:
			var log_mesh := CylinderMesh.new()
			log_mesh.top_radius = .16
			log_mesh.bottom_radius = .17
			log_mesh.height = 1.62
			var stick := mesh_node(log_mesh,bark)
			stick.reparent(pile,false)
			stick.rotation.z = PI/2.
			stick.position = Vector3(0,.29 if j==2 else 0.,0 if j==2 else .17-j*.34)
		var blossom := place("lotus",pos(p,1.05),.55)
		blossom.reparent(pile)
		pickups.append(pile)

func _forest() -> void:
	for i in 430:
		var p := Vector2(rng.randf_range(-76.,76.),rng.randf_range(-59.,70.))
		if absf(p.x-path(p.y))<4. or absf(p.y-8.)<3. or absf(p.x-river(p.y))<8.: continue
		if p.distance_to(SANCTUM)<12 or p.distance_to(FORT)<18 or p.distance_to(CAVE)<14: continue
		if p.distance_to(Vector2(34,38))<14: continue
		if p.x> -43. and p.x<37. and rng.randf()<.74: continue
		var clear := true
		for q in OFFERINGS:
			if p.distance_to(q)<3.: clear = false
		for block in obstacles:
			if p.distance_to(Vector2(block.x,block.y))<block.z+2.: clear = false
		if clear:
			var s := rng.randf_range(.52,1.24)
			landmark("cedar" if i%4 else "tree",p,s,rng.randf()*TAU,.63*s,-.32)
	for i in 130:
		var z := rng.randf_range(-57.,60.)
		if absf(z-8.)<3.: continue
		var p := Vector2(river(z)+(1. if i%2 else -1.)*rng.randf_range(4.,6.2),z)
		place("rock",pos(p,-.13),rng.randf_range(.24,.82),i)

func _animals() -> void:
	for i in 12:
		var human := i<6
		var kind:String = ["human","human_braid","human_wrap"][i%3] if human else "deer"
		var body := place(kind,Vector3.ZERO)
		living.setup(body,i)
		if human: inhabitants.append(body)
		else: animals.append(body)

func _guardian() -> void:
	add_child(guardian)
	var fire := StandardMaterial3D.new()
	fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fire.albedo_color = Color("ff6840")
	var ring := TorusMesh.new()
	ring.inner_radius = .69
	ring.outer_radius = .74
	for j in 3:
		var orbit := mesh_node(ring,fire)
		orbit.reparent(guardian,false)
		orbit.rotation = Vector3(PI/2.,PI*j/3.,0.)
	var core := mesh_node(SphereMesh.new(),fire)
	core.reparent(guardian,false)
	core.scale *= .6
	effect.mesh = ring
	effect.material_override = fire.duplicate()
	effect.material_override.albedo_color = Color("89ffee")
	add_child(effect)

func sync(elapsed:float,dt:float,state:Dictionary) -> void:
	sky.sync(elapsed)
	water.set_shader_parameter("clock",elapsed)
	waterfall.set_shader_parameter("clock",elapsed)
	bridge.visible = state.built
	for i in lights.size():
		lights[i].visible = i in state.lit
	for i in pickups.size():
		pickups[i].visible = i not in state.taken and not state.built
	guardian.visible = state.guard>0
	guardian.position = pos(state.enemy,1.4+.23*sin(elapsed*3))
	guardian.rotation.y = elapsed*2.
	pulse = maxf(0.,pulse-dt)
	effect.visible = pulse>0.
	effect.position = pulse_at
	effect.scale = Vector3.ONE*maxf(.01,8.*(1.-pulse/.55))
	for i in inhabitants.size()+animals.size():
		var human := i<inhabitants.size()
		var body:Node3D = inhabitants[i] if human else animals[i-inhabitants.size()]
		var angle := elapsed*(.32 if human else .47)+i*2.4
		var p:Vector2 = [Vector2(-30,12),Vector2(-30,-9),Vector2(33,22),Vector2(18,-16)][i/3]
		p += Vector2.from_angle(angle)*(2.2+(i%3)*.8)
		body.position = pos(p)
		body.rotation.y = -angle
		living.update(body,{"age":.41,"lifespan":1.},dt,true)

func _ambience() -> void:
	bell.stream = preload("res://assets/sound/bell.wav")
	bell.volume_db = -10.
	bell.max_polyphony = 3
	add_child(bell)
	current.stream = preload("res://assets/sound/stream.wav")
	current.unit_size = 9.
	current.max_distance = 62.
	current.max_db = -5.
	current.volume_db = -7.
	add_child(current)
	current.play()

# A visual extension of Soma. Settlement discoveries still come from the
# island simulation. No new residents are added to the research population.
func grow(level:int) -> void:
	while growth<level:
		var site:Vector2 = [Vector2(26,35),Vector2(42,35),Vector2(34,43)][growth]
		var kind:String = ["hut","hall","watchtower"][growth]
		landmark(kind,site,1.,PI,2.9 if growth==1 else 1.9,-.12)
		growth += 1

extends Node3D

var rng := RandomNumberGenerator.new()
var library := {}
var sky: Node
var backdrop := []
var daylight:DirectionalLight3D
var pools := []
var people := []
var indicators := []
var landscape_changes
var towns
var offerings
var hazard_mat := StandardMaterial3D.new()

func place(kind: String, p: Vector3, magnitude := 1.0, angle := 0.0) -> Node3D:
	var obj: Node3D = library[kind].instantiate()
	# glTF COLOR_0 carries the palette for these untextured assets.
	for part in obj.find_children("*","MeshInstance3D",true,false):
		for surface in part.mesh.get_surface_count():
			part.mesh.surface_get_material(surface).vertex_color_use_as_albedo = true
	add_child(obj)
	obj.position = p
	obj.scale *= magnitude
	obj.rotation.y = angle
	return obj

func shape(mesh: Mesh, p: Vector3, material: Material = null) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	obj.mesh = mesh
	obj.position = p
	obj.material_override = material
	add_child(obj)
	return obj

func disk(radius: float, height: float, mat: Material, p: Vector3) -> MeshInstance3D:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = height
	return shape(cylinder,p,mat)

func radial(a: float, r: float, y: float) -> Vector3:
	return Vector3(r*cos(a), y, r*sin(a))

func paint(tint: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	return mat

func lighting() -> void:
	var env := Environment.new()
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	env.fog_light_color = Color("c0b7d9")
	env.fog_density = 0.0017
	var scene := WorldEnvironment.new()
	scene.environment = env
	add_child(scene)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38,42,0)
	sun.light_color = Color("ffe1af")
	sun.light_energy = 0.81
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 155
	add_child(sun)
	daylight = sun
	sky = preload("res://visuals/cosmos.gd").new()
	add_child(sky)
	sky.setup(sun,env)

func facet(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	var normal := (c-a).cross(b-a).normalized()
	if normal.y < 0:
		normal = -normal
	st.set_normal(normal)
	st.set_color(tint.darkened(rng.randf()*0.115))
	for v in [a,b,c]:
		st.add_vertex(v)

func landscape() -> void:
	var ocean := PlaneMesh.new()
	ocean.size = Vector2(2600,2600)
	var water := ShaderMaterial.new()
	water.shader = preload("res://visuals/ocean.gdshader")
	backdrop.append(shape(ocean,Vector3.DOWN*0.76,water))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := []
	const N := 96
	for i in 21:
		var ring := []
		for j in N:
			var angle := TAU*j/N
			var radius := i*2.5
			var h := 0.0
			if i == 20:
				h = -1.6
				radius += 2+sin(angle*7.0)
			elif i > 0:
				radius += rng.randf_range(-.64,.64)
				angle += rng.randf_range(-.015,.015)
			ring.append(radial(angle,radius,h))
		if i > 0:
			for j in N:
				var k := (j+1)%N
				var col := Color("93b854").lerp(Color("599d5e"),0.5+0.45*sin(j*.3+i*.45))
				if i >= 20:
					col = Color("eabf84")
				elif ring[j].z > -2 and absf(ring[j].x-sin(i*.47)*2.3) < 2.4:
					col = Color("e0bd82")
				facet(st,ring[j],ring[k],rings[j],col)
				if i > 1:
					facet(st,rings[j],ring[k],rings[k],col)
		rings = ring
	# Keep the witness panorama separate from the walkable regional surface.
	var land := st
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Distant mountain chains and suspended crags.
	for i in 168:
		var a := TAU*i/168.0
		var distance := rng.randf_range(180,420)
		var center := radial(a,distance,-3)
		var high := distance*rng.randf_range(.035,.19)
		var width := high*rng.randf_range(.55,1.30)
		var col := Color("213853").lerp(Color("67486e"),rng.randf())
		var previous := []
		for layer in 6:
			var ring := []
			var t := layer*.2
			for j in 11:
				var spread := pow(1.-t,1.7)*rng.randf_range(.60,1.22)
				var h := t+rng.randf_range(-.09,.09)*sin(t*PI)
				ring.append(center+radial(j*TAU/11,spread*width,h*high)+Vector3.RIGHT*t*width*.28)
			if layer > 0:
				for j in 11:
					var k := (j+1)%11
					var tint := col.lerp(Color("ffd09f"),.25 if j%4==0 else .03)
					if layer < 5:
						facet(st,ring[j],ring[k],previous[k],tint)
					facet(st,previous[j],ring[j],previous[k],tint)
			previous = ring
	rng.seed = 221
	for i in 16:
		var p := radial(TAU*i/16+.095,rng.randf_range(109,210),rng.randf_range(22,54))
		var r := rng.randf_range(2,7)
		for j in 10:
			var a := p+radial(TAU*j/10,r,0)
			var b := p+radial(TAU*(j+1)/10,r,0)
			facet(st,a,b,p+Vector3.DOWN*r*1.9,Color("635375"))
			facet(st,b,a,p+Vector3.UP*r*.3,Color("6fb458"))
		backdrop.append(place("tree",p+Vector3.UP*r*.24,r*.145,i))
	var mountains := st.commit()
	st = land
	# Grass tufts share a single mesh with the island.
	for i in 1550:
		var p := radial(rng.randf()*TAU,rng.randf_range(10,47),.005)
		if (p.z > -1 and abs(p.x)<5) or p.distance_to(Vector3(0,0,-8)) < 9:
			continue
		var tint := Color("348353").lerp(Color("c1bf56"),rng.randf())
		for j in 5:
			var end := p+radial(j*2.4,rng.randf_range(.1,.36),rng.randf_range(.15,.5))
			var side := radial(j*2.4+PI*.5,.081,0)
			facet(st,p-side,end,p+side,tint)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_is_srgb = true
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	backdrop.append(shape(mountains,Vector3.ZERO,mat))
	shape(st.commit(),Vector3.ZERO,mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func assemble(world) -> void:
	rng.seed = 431
	for kind in ["shrine","lotus","rock","tree","human","human_braid","human_wrap","deer","hut","hall","watchtower"]:
		library[kind] = load("res://assets/models/%s.glb" % kind)
	lighting()
	landscape()
	place("shrine",Vector3(0,0,-8))
	rng.seed = 128
	for p in world.trees:
		place("tree",Vector3(p.x,0,p.y),(.42 if abs(p.x)<5 and p.y>15 else rng.randf_range(.68,1.10)),rng.randf()*TAU)
		indicators.append(disk(1.0,.04,paint(Color("efac42")),Vector3(p.x,.035,p.y)))
	var lily := paint(Color("3a8969"))
	for i in 105:
		var phi := rng.randf()*TAU
		var p := radial(phi,rng.randf_range(48.4,50.7),-.65)
		place("rock",p,rng.randf_range(.55,2.35),phi)
		if i%2 == 0:
			var flower := radial(phi,rng.randf_range(51,56),-.74)
			disk(.95,.05,lily,flower)
			place("lotus",flower,rng.randf_range(.45,.92),phi)
	hazard_mat.albedo_color = Color("168598")
	for p in world.hazards:
		var center := Vector3(p.x,.021,p.y)
		disk(4.26,.035,paint(Color("d5b57c")),center)
		pools.append(disk(4,.12,hazard_mat,center))
		for j in 8:
			place("rock",center+radial(j*2.4,4.15,-.08),rng.randf_range(.26,.72),j)
	for a in world.agents:
		var actor := place(["human","human_braid","human_wrap"][a.id%3],Vector3(a.pos.x,0,a.pos.y))
		living.setup(actor,a.id)
		people.append(actor)
	setup_farm(world)
	if world.geology.enabled:
		landscape_changes = preload("res://visuals/geology.gd").new()
		add_child(landscape_changes)
	if world.civilization.enabled:
		towns = preload("res://visuals/civilization.gd").new()
		add_child(towns)
	if world.gifts.enabled:
		offerings = preload("res://visuals/offerings.gd").new()
		add_child(offerings)

func sync(world, dt: float) -> void:
	sky.sync(world.elapsed)
	update_fires(world.fires)
	sync_farm(world,dt)
	grow(world)
	if landscape_changes: landscape_changes.sync(world)
	if towns: towns.sync(world)
	if offerings: offerings.sync(world)
	hazard_mat.albedo_color = Color("ce5348") if world.flooding else Color("168598")
	for pool in pools:
		pool.position.y = .16 if world.flooding else .06
	for i in indicators.size():
		indicators[i].visible = world.fruit[i] > 0
		indicators[i].scale = Vector3.ONE*(.8+.085*world.fruit[i])
	for a in world.agents:
		var actor: Node3D = people[a.id]
		var age: float = a.age/a.lifespan
		actor.scale = Vector3.ONE*(.58+.42*smoothstep(0,.31,age)-.065*smoothstep(.75,1.,age))
		var p := Vector3(a.pos.x,world.geology.height(a.pos),a.pos.y)
		var factor := minf(1,dt*14)
		if p.distance_squared_to(actor.position) > 4:
			factor = 1
		living.update(actor,a,dt,p.distance_squared_to(actor.position) > .00025)
		actor.position = actor.position.lerp(p,factor)
		actor.rotation.y = lerp_angle(actor.rotation.y,atan2(a.facing.x,a.facing.y),factor)

var fire_nodes := {}

func make_fire(p: Vector2) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.position = Vector3(p.x,0,p.y)
	var rim := TorusMesh.new()
	rim.inner_radius = 2.32
	rim.outer_radius = 2.48
	var mat := paint(Color("ff6618"))
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var boundary := shape(rim,Vector3.ZERO,mat)
	boundary.reparent(root,false)
	boundary.position.y = .06
	for smoke in [false,true]:
		var plume := CPUParticles3D.new()
		root.add_child(plume)
		plume.amount = 32 if smoke else 135
		plume.lifetime = 3.4 if smoke else 1.15
		plume.preprocess = .8
		plume.position.y = 5 if smoke else 1.25
		plume.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		plume.emission_sphere_radius = 1.2 if smoke else 1.8
		plume.direction = Vector3.UP
		plume.spread = 18
		plume.initial_velocity_min = 2.2
		plume.initial_velocity_max = 7.5
		plume.gravity = Vector3(.9,1.3,.1)
		var mesh := SphereMesh.new()
		mesh.radial_segments = 6
		mesh.rings = 3
		mesh.radius = .65 if smoke else .32
		mesh.height = 1.5
		var particle := StandardMaterial3D.new()
		particle.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		particle.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		particle.vertex_color_use_as_albedo = true
		mesh.material = particle
		plume.mesh = mesh
		var colors := Gradient.new()
		colors.colors = PackedColorArray([Color("533a3990"),Color("92828000")]) if smoke else PackedColorArray([Color("fff678"),Color("ff480200")])
		plume.color_ramp = colors
	return root

func update_fires(fires: Array) -> void:
	for p in fire_nodes.keys():
		if not fires.has(p):
			fire_nodes[p].queue_free()
			fire_nodes.erase(p)
	for p in fires:
		if not fire_nodes.has(p):
			fire_nodes[p] = make_fire(p)

var buildings := {}
var used_sites := []

func grow(world) -> void:
	for region in world.society.regions:
		for stage in region.settlement_level:
			var key: String = region.name+str(stage)
			if buildings.has(key):
				continue
			var center: Vector2 = region.center
			var best := -INF
			var site := center
			for i in 70:
				var q := center+Vector2.from_angle(i*2.39996)*(.5+sqrt(i)*1.24)
				var clearance := 46.-q.length()
				for v in world.trees:
					clearance = minf(clearance,q.distance_to(v)-2.6)
				for plot in world.ecology.plots:
					clearance = minf(clearance,q.distance_to(plot.pos)-2.)
				for v in used_sites:
					clearance = minf(clearance,q.distance_to(v)-3.)
				for v in world.hazards:
					clearance = minf(clearance,q.distance_to(v)-4.)
				if clearance > best:
					best = clearance
					site = q
			used_sites.append(site)
			var kind: String = ["hut","hall","watchtower"][stage]
			var p := Vector3(site.x,0,site.y)
			var obj := place(kind,p,.8,atan2(-p.x,-p.z))
			buildings[key] = obj
			disk(2.4,.06,paint(region.color),p)

var living := preload("res://visuals/living.gd").new()
var deer := []
var fields := []

func setup_farm(world) -> void:
	for animal in world.ecology.animals:
		var obj := place("deer",Vector3(animal.pos.x,0,animal.pos.y))
		living.setup(obj,deer.size())
		deer.append(obj)
	var bed := BoxMesh.new()
	bed.size = Vector3(3.5,.08,3.5)
	var blade := CylinderMesh.new()
	blade.radial_segments = 5
	blade.top_radius = .035
	blade.bottom_radius = .155
	blade.height = 1.
	for plot in world.ecology.plots:
		var p := Vector3(plot.pos.x,.06,plot.pos.y)
		shape(bed,p,paint(Color("965236")))
		var corn := MultiMesh.new()
		corn.transform_format = MultiMesh.TRANSFORM_3D
		corn.mesh = blade
		corn.instance_count = 36
		for j in 36:
			corn.set_instance_transform(j,Transform3D(Basis.IDENTITY,Vector3((j%6-2.5)*.52,.5,(floori(j/6.)-2.5)*.52)))
		var batch := MultiMeshInstance3D.new()
		batch.multimesh = corn
		batch.material_override = paint(Color("7fa529"))
		add_child(batch)
		batch.position = p+Vector3.UP*.04
		fields.append(batch)

func sync_farm(world,dt:float) -> void:
	for i in deer.size():
		var animal: Dictionary = world.ecology.animals[i]
		var obj: Node3D = deer[i]
		var p := Vector3(animal.pos.x,0,animal.pos.y)
		obj.visible = animal.alive
		if not animal.alive: continue
		var mix_rate := 1. if obj.position.distance_to(p)>2 else minf(dt*15,1)
		obj.position = obj.position.lerp(p,mix_rate)
		obj.rotation.y = lerp_angle(obj.rotation.y,atan2(animal.facing.x,animal.facing.y),mix_rate)
		obj.scale = Vector3.ONE*lerpf(.55,1.,smoothstep(0.,8.,world.elapsed-animal.born_at))
		living.update(obj,{},dt,true)
	for i in fields.size():
		var plot: Dictionary = world.ecology.plots[i]
		fields[i].visible = plot.planted
		fields[i].scale.y = .15+plot.growth
		fields[i].material_override.albedo_color = Color("60af49").lerp(Color("ffc83f"),plot.growth)

func regional(on:bool) -> void:
	position.y = .76 if on else 0.
	for part in backdrop: part.visible = not on
	daylight.visible = true

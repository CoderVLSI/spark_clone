extends Node3D
## Metric strategic terrain. The origin marks the home island.
const HALF := 8000.0
const CELLS := 256
const SPACING := HALF * 2 / CELLS
const COAST := Color("dabc84")
var field := FastNoiseLite.new()
var ridge := FastNoiseLite.new()
var wet := FastNoiseLite.new()
var target := Vector2.ZERO
var range_m := 11600.
var azimuth := 0.
var elevation := 1.03
var environment := Environment.new()
var formed := false
var ports := []
var routes := []
var home: Node3D
const VALLEY_BASE := 1420.
const VALLEY_EDGE := Vector2(90,84)
var ground:Node3D
var valley_site := Vector2(1375.,-3687.5)
var heights := PackedFloat32Array()
var sky:Node
var sun:DirectionalLight3D
var water := ShaderMaterial.new()
var travel_env := Environment.new()
var sites := []

func _init() -> void:
	for n in [field,ridge,wet]:
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.fractal_octaves = 4
	field.seed = 108
	field.frequency = .00029
	ridge.seed = 411
	ridge.frequency = .00081
	wet.seed = 772
	wet.frequency = .00032
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("d5e4ea")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("d1e6fd")
	environment.ambient_light_energy = .46
	visible = false

func altitude(p: Vector2) -> float:
	var coast := smoothstep(6100.,8200.,p.length())
	var continent := field.get_noise_2dv(p) + .14 - coast*.67
	var peak := pow(maxf(0,1.-absf(ridge.get_noise_2dv(p))),3.)
	var h := continent*880.+maxf(0.,continent-.18)*peak*2250.
	var channel := absf(wet.get_noise_2dv(p))
	h = lerpf(minf(h,-8.),h,smoothstep(.009,.075,channel))
	if p.length()<250:
		return lerpf(14.,-40.,smoothstep(0.,95.,p.length()))
	return lerpf(-40.,h,smoothstep(250.,690.,p.length()))

func biome(p: Vector2,h: float) -> Color:
	if h < -140: return Color("104c71")
	if h < 0: return Color("168698")
	if h < 38: return COAST
	if h > 850: return Color("edf3fa")
	if h > 530: return Color("9493a5")
	var moisture := wet.get_noise_2dv(p)
	if moisture < -.23: return Color("cf985f")
	if moisture > .14: return Color("24775c")
	return Color("81b759")

func build() -> void:
	if formed: return
	formed = true
	for i in 4:
		var best := Vector2.ZERO
		var cost := INF
		for j in 64:
			var q := Vector2.from_angle(PI*(i*.5-.75)+sin(j*3.7)*.53)*(1800+j*74.)
			var height := altitude(q)
			if height > 50 and absf(height-120.)<cost:
				best = q
				cost = absf(height-120.)
		ports.append(best)

	sites = [Vector2.ZERO]+ports+[valley_site]
	ground = Node3D.new()
	add_child(ground)
	_build_ground()
	sun = DirectionalLight3D.new()
	sun.directional_shadow_max_distance = 105.
	add_child(sun)
	sky = preload("res://visuals/cosmos.gd").new()
	add_child(sky)
	travel_env.fog_enabled = true
	travel_env.fog_density = .00035
	sky.setup(sun,travel_env)
	home = beacon(Vector3.ZERO,Color("ffd476"))
	set_travel(false)

func set_travel(on:bool) -> void:
	sun.shadow_enabled = on
	if on:
		# A previous survey may have moved the same directional light.
		sky._last = -1.
	else:
		sun.light_energy = .88
		sun.light_color = Color.WHITE
		sun.rotation_degrees = Vector3(-49,35,0)

func _build_ground() -> void:
	# Keep the high-level survey samples, with level terraces around camps.
	var stride := CELLS+1
	heights.resize(stride*stride)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in stride:
		for i in stride:
			var p := Vector2(i,j)*SPACING-Vector2.ONE*HALF
			var h := -24. if p.length()<200. else altitude(p)
			for n in range(1,sites.size()):
				var d := p.distance_squared_to(sites[n])
				if n==5 or d<196.*196.:
					if n==5:
						# Let the northern ridge rise out of the terrace. A lower
						# southern saddle leaves a walking route into the valley.
						if d<800.*800.:
							var distance := sqrt(d)
							var crest := 1600.+ridge.get_noise_2dv(p*4.)*260.
							var north := smoothstep(-.2,.75,(valley_site.y-p.y)/maxf(distance,1.))
							var ridge_h := lerpf(VALLEY_BASE-160.,crest,north)
							var shoulder := lerpf(ridge_h,h,smoothstep(365.,800.,distance))
							h = lerpf(VALLEY_BASE-4.,shoulder,smoothstep(185.,335.,distance))
					else:
						h = lerpf(altitude(sites[n]),h,smoothstep(114.,196.,sqrt(d)))
			var k := j*stride+i
			h = maxf(-24.,h)
			heights[k] = h
			st.set_color(biome(p,maxf(0.,h)).srgb_to_linear())
			st.add_vertex(Vector3(p.x,h,p.y))
			if i>0 and j>0:
				for index in [k-stride-1,k-stride,k,k-stride-1,k,k-1]:
					st.add_index(index)
	st.generate_normals()
	var land := MeshInstance3D.new()
	land.mesh = st.commit()
	var earth := ShaderMaterial.new()
	earth.shader = preload("res://visuals/region.gdshader")
	land.material_override = earth
	ground.add_child(land)
	var ocean := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(47000,47000)
	ocean.mesh = plane
	water.shader = preload("res://visuals/sea.gdshader")
	ocean.material_override = water
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.add_child(ocean)

# Barycentric interpolation using the exact NW-SE diagonal in _build_ground.
func floor_at(p:Vector2) -> float:
	var grid := (p+Vector2.ONE*HALF).clamp(Vector2.ZERO,Vector2.ONE*HALF*2.)/SPACING
	var cell := grid.floor().min(Vector2.ONE*(CELLS-1))
	var u := grid-cell
	var i := int(cell.x)+int(cell.y)*(CELLS+1)
	var base := heights[i]*(1.-maxf(u.x,u.y))+heights[i+CELLS+2]*minf(u.x,u.y)
	return base+heights[i+1]*maxf(u.x-u.y,0.)+heights[i+CELLS+1]*maxf(u.y-u.x,0.)

func on_plateau(p:Vector2) -> bool:
	var d := (p-valley_site).abs()
	return d.x<=VALLEY_EDGE.x and d.y<=VALLEY_EDGE.y

func sync_travel(elapsed:float,walking:bool) -> void:
	sky.sync(elapsed)
	water.set_shader_parameter("clock",elapsed)
	home.visible = false
	for pair in routes:
		for pin in pair: pin.visible = false
	sun.shadow_enabled = walking

func beacon(point: Vector3,tint: Color) -> Node3D:
	var pin := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = .48
	m.bottom_radius = 0
	m.height = 1.65
	pin.mesh = m
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = tint
	pin.material_override = paint
	add_child(pin)
	pin.position = point
	return pin

func update_routes(world) -> void:
	# Routes project each established country's trade voyage on the map.
	if routes.is_empty():
		for i in 4:
			var region: Dictionary = world.society.regions[i]
			var p: Vector2 = ports[i]
			var tip := Vector3(p.x,altitude(p)+100,p.y)
			var pin := beacon(tip,region.color)
			var ship := beacon(Vector3.ZERO,region.color)
			routes.append([pin,ship])
	for i in 4:
		var founded: bool = world.society.regions[i].settlement_level >= 3
		var port: Node3D = routes[i][0]
		var ship: Node3D = routes[i][1]
		port.visible = founded
		ship.visible = founded
		var size := maxf(30,range_m*.017)
		port.scale = Vector3.ONE*size
		var progress := pingpong(world.elapsed/(36+i*7.),1.)
		var q: Vector2 = ports[i]*progress
		ship.position = Vector3(q.x,maxf(0,altitude(q))+size*.77,q.y)
		ship.scale = Vector3.ONE*size*.48
	home.visible = true
	home.scale = Vector3.ONE*range_m*.023
	home.position.y = 25+range_m*.02

func survey(cam: Camera3D,move: Vector2,dt: float,world) -> void:
	target += move.normalized().rotated(-azimuth)*dt*range_m*.68
	target = target.clamp(Vector2.ONE*-HALF,Vector2.ONE*HALF)
	var dest := Vector3(target.x,maxf(0,floor_at(target)),target.y)
	cam.position = dest+Vector3(sin(azimuth)*cos(elevation),sin(elevation),cos(azimuth)*cos(elevation))*range_m
	var floor_y := floor_at(Vector2(cam.position.x,cam.position.z))
	cam.position.y = maxf(cam.position.y,floor_y+185)
	cam.look_at(dest)
	update_routes(world)

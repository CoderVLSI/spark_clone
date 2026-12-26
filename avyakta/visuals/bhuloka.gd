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
var sea_level := 0.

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
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var prev := []
	for j in CELLS+1:
		var row := []
		for i in CELLS+1:
			var p := Vector2(i,j)*SPACING-Vector2.ONE*HALF
			var h := altitude(p)
			row.append(Vector3(p.x,maxf(-2,h),p.y))
			if i == 0 or j == 0: continue
			st.set_color(biome(p,h))
			for v in [prev[i-1],prev[i],row[i],prev[i-1],row[i],row[i-1]]:
				st.add_vertex(v)
		prev = row
	st.generate_normals()
	var shape := MeshInstance3D.new()
	shape.mesh = st.commit()
	var terrain := StandardMaterial3D.new()
	terrain.vertex_color_use_as_albedo = true
	terrain.vertex_color_is_srgb = true
	terrain.cull_mode = BaseMaterial3D.CULL_DISABLED
	shape.material_override = terrain
	add_child(shape)
	var sun := DirectionalLight3D.new()
	sun.light_energy = .88
	sun.rotation_degrees = Vector3(-49,35,0)
	add_child(sun)
	home = beacon(Vector3.ZERO,Color("ffd476"))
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
	home.scale = Vector3.ONE*range_m*.023
	home.position.y = 25+range_m*.02

func survey(cam: Camera3D,move: Vector2,dt: float,world) -> void:
	target += move.normalized().rotated(-azimuth)*dt*range_m*.68
	target = target.clamp(Vector2.ONE*-HALF,Vector2.ONE*HALF)
	var dest := Vector3(target.x,maxf(0,altitude(target)),target.y)
	cam.position = dest+Vector3(sin(azimuth)*cos(elevation),sin(elevation),cos(azimuth)*cos(elevation))*range_m
	var floor_y := altitude(Vector2(cam.position.x,cam.position.z))
	cam.position.y = maxf(cam.position.y,floor_y+185)
	cam.look_at(dest)
	update_routes(world)

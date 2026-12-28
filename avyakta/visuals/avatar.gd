extends Node3D
## Source in human form. The caller owns the root transform and movement.
const GOLD := Color("ffbf43")
const GLEAM := Color("fff1a4")
const JADE := Color("51ffdf")
const REVEAL := 1.35
var _living := preload("res://visuals/living.gd").new()
var _body: Node3D
var _halo: MeshInstance3D
var _silk := ImmediateMesh.new()
var _ripple: MeshInstance3D
var _light := OmniLight3D.new()
var _age := REVEAL
var _time := 0.
var _wind := 0.
var _state := {"life":1,"age":.4,"lifespan":1.,"action":"explore"}

func setup(island) -> void:
	_body = island.place("human", Vector3.ZERO)
	_body.reparent(self, false)
	_living.setup(_body, 0)
	_body.get_meta("Attire").albedo_color = Color("087877")
	_body.get_meta("Mantle").albedo_color = GOLD
	_body.get_meta("Skin").albedo_color = Color("b96942")
	_halo = _ornament(_lotus())
	_halo.position = Vector3(0,1.643,-.243)
	_ornament(_silk)
	var ring := TorusMesh.new()
	ring.inner_radius = .975
	ring.outer_radius = 1.
	ring.ring_segments = 6
	_ripple = _ornament(ring)
	_ripple.position.y = .045
	_ripple.material_override.vertex_color_use_as_albedo = false
	_ripple.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_light.position.y = 1.23
	_light.omni_range = 5.8
	_light.light_color = Color("ffdd90")
	add_child(_light)
	animate(0., false, false, false)

func _ornament(mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.mesh = mesh
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

# One two-sided surface for the aureole. Leave the centre open over the head.
func _strip(st: SurfaceTool, a: Vector2, b: Vector2, width: float, tint: Color, z := 0.) -> void:
	var n := (b-a).normalized().orthogonal()*width*.5
	st.set_color(tint)
	for p in [a+n,a-n,b+n,b+n,a-n,b-n]:
		st.add_vertex(Vector3(p.x,p.y,z))

func _lotus() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 96:
		var a := Vector2.from_angle(TAU*i/96)
		var b := Vector2.from_angle(TAU*(i+1)/96)
		_strip(st,a*.247,b*.247,.015,GOLD)
		_strip(st,a*.262,b*.262,.005,GLEAM)
		if i%6 < 4:
			_strip(st,a*.377,b*.377,.007,JADE)
	for i in 16:
		var axis := Vector2.from_angle(TAU*i/16)
		var right := axis.orthogonal()
		var length := .407 if i%2 else .45
		for side in [-1,1]:
			var prev := axis*.265
			for j in range(1,7):
				var u := j/6.
				var point: Vector2 = axis*lerpf(.265,length,u)+right*side*.048*sin(u*PI)
				_strip(st,prev,point,.009,GOLD if side==1 else GLEAM,.006)
				prev = point
		_strip(st,axis*.295,axis*.343,.016,JADE,.012)
		if i%2==0:
			_strip(st,axis*.462,axis*.486,.022,GLEAM,.01)
	return st.commit()

# A folded stole with a woven edge trails from the left shoulder.
func _stole() -> void:
	_silk.clear_surfaces()
	_silk.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var last: Array[Vector3] = []
	for i in 17:
		var u := i/16.
		var phase := _time*(3.+4.*_wind)-u*7.
		var point := Vector3(
			-.145+u*(.12+.14*sin(phase*.7)),
			1.38-u*(.98-.33*_wind)+u*.07*sin(phase),
			-.065-.135*smoothstep(0,.16,u)-u*(.16+.7*_wind)+.05*u*cos(phase))
		var row: Array[Vector3] = []
		for w in [-1.,-.8,.8,1.]:
			row.append(point+Vector3(w*.082,0,w*.04*sin(phase)))
		if i>0:
			for j in 3:
				_silk.surface_set_color((GOLD if j==1 else GLEAM) if i!=15 else JADE)
				for v in [last[j],row[j],row[j+1],row[j+1],last[j+1],last[j]]:
					_silk.surface_add_vertex(v)
		last = row
	_silk.surface_end()

func manifest() -> void:
	_age = 0.
	_time = 0.
	_wind = 0.
	_halo.rotation.z = 0.
	animate(0.,false,false,not visible)

func animate(dt: float, moving: bool, running: bool, first_person: bool) -> void:
	visible = not first_person
	_age = minf(_age+dt,REVEAL)
	_time += dt
	var pulse := 1.-_age/REVEAL
	_wind = lerpf(_wind,(1. if running else .46) if moving else 0.,1.-exp(-dt*6))
	_state.action = "flee" if running else "explore"
	_living.update(_body,_state,dt,moving)
	_light.light_energy = 5.*pulse*pulse
	_light.visible = pulse>0.
	_ripple.visible = pulse>0.
	_ripple.scale = Vector3.ONE*(.34+2.65*(1.-pulse*pulse))
	_ripple.material_override.albedo_color = Color(GLEAM,pulse)
	_halo.rotation.z += dt*(.14+pulse*2.)
	_halo.scale = Vector3.ONE*(.022+.978*smoothstep(0.,.62,_age)+.022*sin(_time*2))
	_halo.position.y = 1.645+.014*sin(_time*2.)
	if visible:
		_stole()

const ROBES := [["087877","ffbf43"],["852941","ffdc92"],["2e4096","4affdb"],["f7e1ba","e26029"]]

func dress(index:int) -> void:
	var colors:Array = ROBES[posmod(index,ROBES.size())]
	_body.get_meta("Attire").albedo_color = Color(colors[0])
	_body.get_meta("Mantle").albedo_color = Color(colors[1])

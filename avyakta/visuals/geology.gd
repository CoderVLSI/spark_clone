extends Node3D
## Terrain additions share the simulation's local coordinate system. The
## renderer is rebuilt only on a course change, impact or change in flow.
var _revision := -1
var _structures := -1
var _stone := MeshInstance3D.new()
var _water := MeshInstance3D.new()
var _stream := ShaderMaterial.new()

func _ready() -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_stone.material_override = mat
	add_child(_stone)
	_stream.shader = preload("res://visuals/stream.gdshader")
	_water.material_override = _stream
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_water)

func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,tone:Color) -> void:
	var normal := (c-a).cross(b-a)
	if normal.length_squared()<1e-11: return
	st.set_normal(normal.normalized() if normal.y>=0 else -normal.normalized())
	st.set_color(tone)
	st.add_vertex(a)
	st.add_vertex(b if normal.y>=0 else c)
	st.add_vertex(c if normal.y>=0 else b)

func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,tone:Color) -> void:
	_tri(st,a,b,c,tone)
	_tri(st,a,c,d,tone.darkened(.07))

func _cone(st:SurfaceTool,site:Dictionary,g) -> void:
	var previous := PackedVector3Array()
	for k in 11:
		var row := PackedVector3Array()
		for j in 44:
			var angle := TAU*(j+.16*sin(k+j*2.))/44.
			var r:float = [.0,.13,.22,.3,.42,.55,.67,.78,.88,.96,1.][k]
			if k>2 and k<10: r += .021*cos(j*1.73+k*.38)
			var p:Vector2 = site.center+Vector2.from_angle(angle)*r*site.radius
			row.append(Vector3(p.x,g.rock_height(p)+(.012 if k<10 else -.012),p.y))
		if k>0:
			for j in row.size():
				var n := (j+1)%row.size()
				var hue := (cos(j*2.4)+.5*sin(j*3.1+k*.68)+1.5)/3.
				var tone := Color("4c3c46").lerp(Color("a3725c"),hue)
				if k<3: tone = Color("4b3032").lerp(Color("7f4d3a"),hue)
				if k==3: tone = tone.lightened(.22)
				if k>=9: tone = tone.lerp(Color("aa9d58"),hue*.62)
				_quad(st,previous[j],previous[n],row[n],row[j],tone)
		previous = row

# Each strip follows a centreline used for collision queries. Reuse vertices
# across successive bends to keep the river and the rock lips watertight.
func _strip(st:SurfaceTool,path:PackedVector2Array,offsets:Array,colors:Array,g,mode:String) -> void:
	var previous := PackedVector3Array()
	# The last six metres are the sloping beach outside the walkable radius.
	# Carry the river through the sand until it meets the surrounding ocean.
	if mode!="rift":
		var mouth := path[path.size()-1]
		path = path.duplicate()
		for step in range(1,8):
			path.append(mouth+mouth.normalized()*step)
	for i in path.size():
		var direction := path[maxi(0,i-1)].direction_to(path[mini(path.size()-1,i+1)])
		var normal := direction.orthogonal()
		var row := PackedVector3Array()
		for offset in offsets:
			var p:Vector2 = path[i]+normal*offset
			var y:float = g.height(p)-maxf(0.,path[i].length()-48.)*.20
			match mode:
				"rift": y += .032
				"water": y += .16 if g._wet else .105
				"dried": y += .009
				"bank": y += .019+maxf(0.,absf(offset)-g.water_width())*.067
			row.append(Vector3(p.x,y,p.y))
		if i>0:
			for j in colors.size():
				var tint:Color = colors[j]
				_quad(st,previous[j],row[j],row[j+1],previous[j+1],tint.darkened(.044*(i%4)))
		previous = row

func _build(g) -> void:
	var earth := SurfaceTool.new()
	earth.begin(Mesh.PRIMITIVE_TRIANGLES)
	for site in g.cones: _cone(earth,site,g)
	for path in g.old_beds:
		_strip(earth,path,[-1.48,-.72,.72,1.48],[Color("ad9e5d"),Color("936e48"),Color("af925c")],g,"dried")
	for path in g.rifts:
		_strip(earth,path,[-1.28,-.64,-.19,0.,.19,.64,1.28],
			[Color("9c744d"),Color("49333e"),Color("1b1927"),Color("281d27"),Color("684337"),Color("b08963")],g,"rift")
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var width:float = g.water_width()
	for path in g.channels:
		_strip(earth,path,[-width-.59,-width,width,width+.59],
			[Color("d2ac73"),Color("846546"),Color("e3b876")],g,"bank")
		_strip(surface,path,[-width,0.,width],[Color.WHITE,Color.WHITE],g,"water")
	_stone.mesh = earth.commit() if g.cones or g.rifts or g.channels else null
	_water.mesh = surface.commit() if g.channels else null

func _elevate(node:Node3D,g) -> void:
	if not node.has_meta("island_base_y"): node.set_meta("island_base_y",node.position.y)
	node.position.y = float(node.get_meta("island_base_y"))+g.height(Vector2(node.position.x,node.position.z))

func sync(w) -> void:
	var g = w.geology
	visible = g.enabled and g.revision>0
	if not visible: return
	var island = get_parent()
	if _revision!=g.revision or _structures!=island.buildings.size():
		if _revision!=g.revision: _build(g)
		_revision = g.revision
		_structures = island.buildings.size()
		for child in island.get_children():
			if not child is Node3D or child.position.length_squared()>2304.: continue
			if child.scene_file_path.ends_with("/tree.glb") or child in island.buildings.values() or child in island.fields:
				_elevate(child,g)
			elif child is MeshInstance3D and (child.mesh is BoxMesh or child.mesh is CylinderMesh) and child not in island.pools:
				_elevate(child,g)
	_stream.set_shader_parameter("clock",w.elapsed)
	for p in island.fire_nodes:
		island.fire_nodes[p].position.y = g.height(p)
	for deer in island.deer:
		if deer.visible: deer.position.y = g.height(Vector2(deer.position.x,deer.position.z))

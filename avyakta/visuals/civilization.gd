extends Node3D
## Static structures share the imported village mesh library. Rebuild only
## after a new district project or an older settlement claims a building site.
var structures := []
var roads := MeshInstance3D.new()
var _revision := -1
var _older := -1
var _land := -1
var _sites := []
var _lots := {}
var _built := {}
var _courses := []
var _brass := Color("e1aa4d")
var _earth := Color("a26340")
var _plants:MultiMesh

func _ready() -> void:
	add_child(roads)
	_plants = MultiMesh.new()
	_plants.transform_format = MultiMesh.TRANSFORM_3D
	_plants.use_colors = true
	var wheat := CylinderMesh.new()
	wheat.radial_segments = 5
	wheat.bottom_radius = .14
	wheat.top_radius = .042
	wheat.height = .73
	wheat.rings = 1
	_plants.mesh = wheat
	_plants.instance_count = 72
	for i in 72:
		var x := i%9
		var z := floori(i/9.)
		var height := 1.+.15*sin(i*6.7)
		var pos := Vector3((x-4)*.36,.365*height,(z-3.5)*.4)
		_plants.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3(1,height,1)),pos))
		_plants.set_instance_color(i,Color("74a336").lerp(Color("ffc64e"),.5+.5*sin(i*.85)))

func sync(w) -> void:
	visible = w.civilization.enabled
	if not visible: return
	var island = get_parent()
	var rebuild:bool = w.civilization.revision!=_revision or (w.civilization.revision>0 and _older!=island.buildings.size())
	if rebuild:
		_revision = w.civilization.revision
		if _older!=island.buildings.size() and _revision>0:
			# Reserve the final street plan. A later road or farm must never
			# move an existing house away from its avatar collision shape.
			_older = island.buildings.size()
			_sites = island.used_sites.duplicate()
			_courses.clear()
			for r in w.society.regions:
				_courses.append_array(w.civilization.route(r.center))
			for i in w.civilization.towns.size():
				for kind in ["temples","houses","farms","gate"]:
					for j in {"temples":1,"houses":3,"farms":2,"gate":1}[kind]:
						_lots[[i,kind,j]] = _site(w,w.society.regions[i].center)
		for i in w.civilization.towns.size():
			var town:Dictionary = w.civilization.towns[i]
			for kind in ["temples","houses","farms","gate"]:
				for j in (int(town.city) if kind=="gate" else town[kind]):
					var key := [i,kind,j]
					if not _built.has(key): _built[key] = _district(w,i,kind)
					var pos:Vector2 = _lots[key]
					var obj:Node3D = _built[key]
					obj.position = Vector3(pos.x,0,pos.y)
					var direction:Vector2 = w.society.regions[i].center-pos
					obj.rotation.y = atan2(direction.x,direction.y)
	if rebuild or _land!=w.geology.revision:
		_land = w.geology.revision
		for obj in structures:
			obj.position.y = w.geology.height(Vector2(obj.position.x,obj.position.z))
		_pave(w)

func _site(w,center:Vector2) -> Vector2:
	var best := -INF
	var site := center
	for i in 100:
		var q := center+Vector2.from_angle(i*2.39996)*(6.+sqrt(i)*.85)
		var gap := minf(45.-q.length(),q.distance_to(w.SHRINE)-8.)
		for v in w.trees: gap = minf(gap,q.distance_to(v)-2.3)
		for v in _sites: gap = minf(gap,q.distance_to(v)-3.)
		for plot in w.ecology.plots: gap = minf(gap,q.distance_to(plot.pos)-2.)
		for v in w.hazards: gap = minf(gap,q.distance_to(v)-4.)
		for seg in _courses:
			gap = minf(gap,q.distance_to(Geometry2D.get_closest_point_to_segment(q,seg[0],seg[1]))-1.)
		if gap>best:
			best = gap
			site = q
	_sites.append(site)
	return site

func _box(parent:Node3D,p:Vector3,d:Vector3,tint:Color) -> void:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = d
	node.mesh = box
	node.position = p
	node.material_override = get_parent().paint(tint)
	parent.add_child(node)

func _district(w,i:int,kind:String) -> Node3D:
	var r:Dictionary = w.society.regions[i]
	var obj := Node3D.new()
	add_child(obj)
	structures.append(obj)
	var island = get_parent()
	if kind=="farms":
		_box(obj,Vector3(0,.025,0),Vector3(3.45,.085,3.45),_earth)
		var plants := MultiMeshInstance3D.new()
		plants.multimesh = _plants
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		plants.material_override = mat
		plants.position.y = .06
		obj.add_child(plants)
	elif kind=="gate":
		for sign_ in [-1,1]:
			_box(obj,Vector3(1.48*sign_,2.,0),Vector3(.31,4.,.31),_earth)
			_box(obj,Vector3(1.48*sign_,.28,0),Vector3(.58,.56,.58),_brass)
			_box(obj,Vector3(1.48*sign_,4.2,0),Vector3(.24,.8,.24),_brass)
			_box(obj,Vector3(1.03*sign_,2.81,0),Vector3(.53,1.43,.06),r.color)
		_box(obj,Vector3(0,3.66,0),Vector3(3.9,.27,.5),_brass)
		_box(obj,Vector3(0,3.98,0),Vector3(3.65,.28,.65),_earth)
	else:
		var temple := kind=="temples"
		obj.set_meta("half",1.78 if temple else 1.25)
		var model:Node3D = island.library["shrine" if temple else "hut"].instantiate()
		obj.add_child(model)
		model.scale *= .29 if temple else .76
		for mesh in model.find_children("*","MeshInstance3D",true,false):
			for surface in mesh.mesh.get_surface_count():
				mesh.mesh.surface_get_material(surface).vertex_color_use_as_albedo = true
		if temple:
			_box(obj,Vector3(0,.04,0),Vector3(3.76,.12,3.76),r.color)

	return obj

func _pave(w) -> void:
	var paths:Array = w.civilization.roads
	if paths.is_empty():
		roads.mesh = null
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for segment in paths:
		var a:Vector2 = segment[0]
		var b:Vector2 = segment[1]
		var n := ceili(a.distance_to(b)*1.8)
		var side := a.direction_to(b).orthogonal()
		var edges := [-1.1,-.91,.91,1.1]
		for j in n:
			var from := a.lerp(b,float(j)/n)
			var to := a.lerp(b,float(j+1)/n)
			for k in 3:
				st.set_color(Color("cc9c61").lerp(Color("f2cf96"),.45+.18*sin(j*16.)) if k==1 else _earth)
				for index in [0,1,2,2,1,3]:
					var point:Vector2 = (from if index<2 else to)+side*edges[k+index%2]
					st.add_vertex(Vector3(point.x,.069+w.geology.height(point),point.y))
	st.generate_normals()
	roads.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	roads.material_override = mat
	roads.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

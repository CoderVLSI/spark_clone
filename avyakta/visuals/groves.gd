extends Node3D
## Regional scenery is a pure function of tile coordinates. The resident
## simulation never consumes these random numbers or counts these trees.
const TILE := 48.
const CLEAR := 22.
const STEP := 8.
var _terrain
var _sites := []
var _meshes := {}
var _woods := {}
var _meadow := {}
var _blocks := {}
var _last := Vector2i.MAX
var _patches := FastNoiseLite.new()

func setup(terrain,library:Dictionary,sites:Array) -> void:
	_terrain = terrain
	_sites = sites.duplicate()
	_patches.seed = 241
	_patches.frequency = .052
	_patches.fractal_octaves = 2
	for kind in ["cedar","tree","rock"]:
		var source:Node3D = library[kind].instantiate()
		var part:MeshInstance3D = source.find_children("*","MeshInstance3D",true,false).front()
		_meshes[kind] = part.mesh
		source.free()
	_meshes.grass = _tuft(false,false)
	_meshes.straw = _tuft(true,false)
	_meshes.flowers = _tuft(false,true)

func _tuft(dry:bool,flowers:bool) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dark := Color("926532") if dry else Color("407037")
	var light := Color("f6d183") if dry else Color("b1d557")
	st.set_normal(Vector3.UP)
	for i in 14:
		var d := Vector3(sin(i*2.4),0.,cos(i*2.4))
		var base := d*(.24 if i%2 else .09)
		var side := d.cross(Vector3.UP)*.052
		var tip := base+Vector3.UP*(.28+.06*(i%5))+d*.12
		st.set_color(dark)
		st.add_vertex(base-side-Vector3.UP*.23)
		st.add_vertex(base+side-Vector3.UP*.23)
		st.set_color(light)
		st.add_vertex(tip)
		if flowers and i%3==0:
			st.set_color(Color("ffb930") if i%2 else Color("fff4da"))
			for j in 5:
				var ray := Vector3(cos(j*TAU/5),.42,sin(j*TAU/5))*.12
				var w := ray.cross(Vector3.UP)*.62
				for v in [tip,tip+ray+w,tip+ray-w]:
					st.add_vertex(v)
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0,mat)
	return mesh

func _batch(node:Node3D,groups:Dictionary,grass:bool) -> void:
	for kind in groups:
		var transforms:Array = groups[kind]
		if transforms.is_empty(): continue
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = _meshes[kind]
		batch.instance_count = transforms.size()
		for i in transforms.size():
			batch.set_instance_transform(i,transforms[i])
		var cluster := MultiMeshInstance3D.new()
		cluster.multimesh = batch
		if grass:
			cluster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(cluster)

func _reserved(p:Vector2,pad:float) -> bool:
	if p.distance_squared_to(_terrain.valley_site)<132.*132.: return true
	for site in _sites:
		if p.distance_squared_to(site)<(CLEAR+pad)*(CLEAR+pad): return true
	return false

func _tile(key:Vector2i,grass:bool) -> Node3D:
	var base := Vector2(key)*TILE
	var node := Node3D.new()
	node.position = Vector3(base.x,0.,base.y)
	add_child(node)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([key,grass,108])
	if grass:
		var tufts := {"grass":[],"flowers":[],"straw":[]}
		for i in 432:
			var p := base+Vector2(rng.randf(),rng.randf())*TILE
			if _reserved(p,.6): continue
			var h:float = _terrain.floor_at(p)
			if h<1. or h>630.: continue
			var dry:bool = h<38. or _terrain.wet.get_noise_2dv(p)<-.23
			var cover := _patches.get_noise_2dv(p)
			if cover<(.12 if dry else -.28): continue
			var kind := "straw" if dry else ("flowers" if rng.randf()<.16 else "grass")
			var basis := Basis(Vector3.UP,rng.randf()*TAU)*rng.randf_range(.6,1.35)
			tufts[kind].append(Transform3D(basis,Vector3(p.x-base.x,h,p.y-base.y)))
		_batch(node,tufts,true)
	else:
		var trees := {"rock":[],"tree":[],"cedar":[]}
		_blocks[key] = []
		for i in 36:
			# Inset centres so even the widest collider stays in its cell.
			var offset := Vector2(i%6,i/6)*STEP+Vector2(rng.randf_range(2.,6.),rng.randf_range(2.,6.))
			var p := base+offset
			var h:float = _terrain.floor_at(p)
			if h<.2 or _reserved(p,6.): continue
			var wet:float = _terrain.wet.get_noise_2dv(p)
			var density := .63 if wet>.14 else (.12 if wet<-.23 else .34)
			if h<38. or h>530.: density *= .4
			if rng.randf()>density+.12+_patches.get_noise_2dv(p)*.38: continue
			var slope := Vector2(_terrain.floor_at(p+Vector2.RIGHT)-h,_terrain.floor_at(p+Vector2.DOWN)-h).length()
			var kind := "cedar" if h>305. or slope>.58 or rng.randf()<.24 else "tree"
			if h>745. or slope>1.28 or rng.randf()<.15: kind = "rock"
			var s := rng.randf_range(.54,1.45 if kind=="rock" else 1.08)
			var radius:float = {"cedar":.41,"tree":.96,"rock":1.}[kind]*s+.28
			var sink := .08 if kind=="rock" else minf(.78,slope*.56+.1)
			var basis := Basis(Vector3.UP,rng.randf()*TAU)*s
			trees[kind].append(Transform3D(basis,Vector3(offset.x,h-sink,offset.y)))
			_blocks[key].append(Vector3(p.x,p.y,radius))
		_batch(node,trees,false)
	return node

func refresh(p:Vector2) -> void:
	var center := Vector2i((p/TILE).floor())
	if center==_last: return
	_last = center
	for grass in [false,true]:
		var active := _meadow if grass else _woods
		var radius := 1 if grass else 2
		var bounds := Rect2i(center-Vector2i.ONE*radius,Vector2i.ONE*(2*radius+1))
		for key in active.keys():
			if not bounds.has_point(key):
				active[key].free()
				active.erase(key)
				if not grass: _blocks.erase(key)
		for z in range(bounds.position.y,bounds.end.y):
			for x in range(bounds.position.x,bounds.end.x):
				var key := Vector2i(x,z)
				if active.has(key): continue
				if absf((x+.5)*TILE)>=_terrain.HALF or absf((z+.5)*TILE)>=_terrain.HALF: continue
				active[key] = _tile(key,grass)

func resolve(p:Vector2) -> Vector2:
	var key := Vector2i((p/TILE).floor())
	if not _blocks.has(key): return p
	for block in _blocks[key]:
		var center := Vector2(block.x,block.y)
		var d := p-center
		if d.length_squared()<block.z*block.z:
			return center+(Vector2.RIGHT if d.is_zero_approx() else d.normalized())*block.z
	return p

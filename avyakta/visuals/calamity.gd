extends Node3D
## Local island hazards. Meshes are built on first use and animated entirely
## from event age. Pausing or restoring the simulation reproduces the pose.
const CINDER := Color("342739")
const MAGMA := Color("ff5023")
const HOT := Color("ffdf66")
const FLASH := Color("dbffff")
var _kind := ""
var _groups := {}
var _rim:MeshInstance3D
var _ripple:MeshInstance3D
var _cracks:MeshInstance3D
var _rubble:MultiMesh
var _dust:MultiMesh
var _strikes := []
var _cloud:MultiMesh
var _cone:Node3D
var _smoke:MultiMesh
var _sparks:MultiMesh
var _light:OmniLight3D
var _st := SurfaceTool.new()

func _ready() -> void:
	visible = false
	_light = OmniLight3D.new()
	_light.omni_range = 14.
	add_child(_light)
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 120:
		var a := TAU*i/120.
		var b := TAU*(i+1)/120.
		_quad(_at(a,.987),_at(a,1.),_at(b,1.),_at(b,.987),Color.WHITE)
		if i%5!=4:
			_quad(_at(a,.955),_at(a,.969),_at(b,.969),_at(b,.955),Color.WHITE)
		if i%10==0:
			_tri(_at(a-.045,.925),_at(a+.045,.925),_at(a,.831),Color.WHITE)
	_rim = _finish(self,true)
	_rim.position.y = .12
	var torus := TorusMesh.new()
	torus.outer_radius = 1.
	torus.inner_radius = .983
	torus.rings = 72
	torus.ring_segments = 4
	_ripple = MeshInstance3D.new()
	_ripple.mesh = torus
	_ripple.material_override = _paint(true)
	_ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ripple)

func _at(a:float,r:float,y:=0.) -> Vector3:
	return Vector3(cos(a)*r,y,sin(a)*r)

func _paint(bright:bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if bright: mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat

func _tri(a:Vector3,b:Vector3,c:Vector3,col:Color) -> void:
	_st.set_color(col)
	_st.add_vertex(a)
	_st.add_vertex(b)
	_st.add_vertex(c)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color) -> void:
	_tri(a,b,c,col)
	_tri(a,c,d,col)

func _finish(parent:Node3D,bright:=false) -> MeshInstance3D:
	_st.generate_normals()
	var part := MeshInstance3D.new()
	part.mesh = _st.commit()
	part.material_override = _paint(bright)
	if bright: part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part

# Debris, smoke and incandescent ejecta each use one draw batch.
func _batch(parent:Node3D,count:int,bright:=false) -> MultiMesh:
	var node := MultiMeshInstance3D.new()
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	var sphere := SphereMesh.new()
	sphere.radial_segments = 7
	sphere.rings = 3
	m.mesh = sphere
	m.instance_count = count
	node.multimesh = m
	node.material_override = _paint(bright)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return m

func _place(m:MultiMesh,i:int,p:Vector3,size_:Vector3,col:Color) -> void:
	m.set_instance_transform(i,Transform3D(Basis(Vector3.UP,i*2.4).scaled(size_),p))
	m.set_instance_color(i,col)

func _quake_mesh(parent:Node3D) -> void:
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		var a := i*TAU/12.
		var prev := Vector3.ZERO
		for j in 11:
			var u := (j+1)/11.
			var point := _at(a+sin(i*7.+j*4.)*.143,u*(.78+.17*cos(i*8.)))
			var w := _at(a+PI*.5,.026*(1.07-u))
			_quad(prev-w,prev+w,point+w*.6,point-w*.6,CINDER)
			if j%3==1:
				var end := point+_at(a+sin(i+j)*1.2,.16)
				_tri(point-w*.65,point+w*.65,end,CINDER)
			prev = point
	_cracks = _finish(parent,true)
	_cracks.position.y = .097
	_rubble = _batch(parent,64)
	_dust = _batch(parent,44)

func _quake(t:float,r:float,envelope:float) -> void:
	var spread := r*maxf(.001,smoothstep(0.,.72,t))
	_cracks.scale = Vector3(spread,1,spread)
	for i in _rubble.instance_count:
		var p := _at(i*2.4,r*(.18+.73*fposmod(i*.627,1.)))
		var phase := fposmod(t*1.34-i*.318,1.)
		var size_ := (.55+.87*fposmod(i*.291,1.))*envelope
		p.y = size_*(4.*phase*(1.-phase)*1.37-.1)
		_place(_rubble,i,p,Vector3(.97,1.3,.84)*size_,CINDER.lerp(Color("ae8061"),i%7/7.))
	for i in _dust.instance_count:
		var u := fposmod(.61*t+i*.382,1.)
		var p := _at(i*2.4,r*(.18+.6*fposmod(i*.327,1.)+.16*u),u*1.84)
		_place(_dust,i,p,Vector3(2.,1.,2.)*sin(u*PI)*envelope,Color("ccad80"))
	_light.light_energy = 0.

func _bolt(a:Vector3,b:Vector3,width:float,tint:Color) -> void:
	for axis in [Vector3.RIGHT,Vector3.BACK]:
		var w:Vector3 = axis*width
		_quad(a-w,a+w,b+w,b-w,tint)

func _storm_mesh(parent:Node3D) -> void:
	_cloud = _batch(parent,19)
	for pulse in 3:
		_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var prev := Vector3.ZERO
		for i in range(1,19):
			var a := i*1.87+pulse*4.
			var p := _at(a,1.6+.98*cos(i*4.6+pulse),i*1.82)
			_bolt(prev,p,.22,FLASH)
			if i%3==1:
				var q := p
				for j in 5:
					var end := q+_at(a+sin(j*4.8)*.68,1.65,-1.11+.48*cos(j*4.))
					_bolt(q,end,.12-j*.016,Color("83b9ff"))
					q = end
			prev = p
		_strikes.append(_finish(parent,true))

func _storm(t:float,envelope:float) -> void:
	var phase := fposmod(t,1.)
	var burst := 1.-smoothstep(.06,.49,phase)
	for i in _strikes.size():
		_strikes[i].visible = t>=0. and i==floori(t)%3 and phase<.49
		_strikes[i].material_override.albedo_color = Color("719dff").lerp(Color.WHITE,burst)
	for i in _cloud.instance_count:
		var a := i*2.4+.046*t
		var p := _at(a,9.*sqrt(i/19.),33.+sin(i*4.2+t*.7)*1.5)
		var col := Color("302e4d").lerp(Color("848cb7"),.5+.4*cos(i*2.3))
		_place(_cloud,i,p,Vector3(10.,6.,8.)*envelope,col)
	_light.position.y = 5.
	_light.light_color = Color("99ddff")
	_light.light_energy = 4.5*burst if t>=0. else 0.

func _eruption_mesh(parent:Node3D) -> void:
	_cone = Node3D.new()
	parent.add_child(_cone)
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous := []
	for k in 6:
		var row := []
		for j in 40:
			var a := TAU*j/40.
			var r:float = [10.6,7.4,4.9,3.2,2.36,1.8][k]
			var h:float = [-.54,2.,5.3,8.8,11.2,10.5][k]
			row.append(_at(a,r*(1.+.076*sin(9*a)+.035*cos(j*4.7+k)),h+.36*sin(a*6.+k)))
		if k>0:
			for j in 40:
				var n := (j+1)%40
				var color := CINDER.lerp(Color("94544a"),.38+.32*cos(j*1.8+k*.43))
				_quad(previous[j],previous[n],row[n],row[j],color)
		previous = row
	_finish(_cone)
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 40:
		_tri(Vector3(0,11.35,0),previous[j],previous[(j+1)%40],HOT)
	for j in 9:
		var a := j*TAU/9.
		var prev := _at(a,1.56,11.43)
		for k in 5:
			var h:float = [11.65,9.1,5.6,2.32,.26][k]
			var r:float = [2.66,3.79,5.59,8.26,11.4][k]
			var p := _at(a+sin(k*2.+j)*.083,r,h)
			var w := _at(a+PI*.5,.57+.23*sin(j*5.+k))
			_quad(prev-w,prev+w,p+w,p-w,MAGMA)
			var lift := _at(a,.065,.044)
			_quad(prev-w*.32+lift,prev+w*.32+lift,p+w*.32+lift,p-w*.32+lift,HOT)
			prev = p
	_finish(_cone,true)
	_smoke = _batch(parent,34)
	_sparks = _batch(parent,122,true)

func _eruption(t:float,envelope:float) -> void:
	var rise := maxf(.001,smoothstep(-1.6,.88,t))
	_cone.scale = Vector3(1.,rise*maxf(envelope,.001),1.)
	var vent := 11.3*_cone.scale.y
	for i in _smoke.instance_count:
		var u := fposmod(t*.267+i*.618,1.)
		var p := _at(i*2.4,u*5.,vent+u*24.)
		p.x += u*u*8.
		var col := Color("ff7b20").lerp(Color("433340"),smoothstep(.01,.25,u))
		col = col.lerp(Color("b39fa0"),u*.76)
		var size_ := (3.+u*9.)*smoothstep(0.,.23,u)*(1.-smoothstep(.82,1.,u))*envelope
		_place(_smoke,i,p,Vector3(1.,1.19,.91)*size_,col)
	for i in _sparks.instance_count:
		var u := fposmod(t*(.44+.13*sin(i))+i*.382,1.)
		var top := 6.+5.*cos(i*5.2)
		var p := _at(i*2.4, u*(10.+5.*sin(i*3.42)),vent*(1.-u)+4.*top*u*(1.-u))
		var size_ := (.19+.26*fposmod(i*.317,1.))*envelope
		_place(_sparks,i,p,Vector3(.85,1.55,.85)*size_,HOT.lerp(MAGMA,u))
	_light.position.y = vent+1.
	_light.light_color = MAGMA
	_light.light_energy = envelope*(3.8+.7*sin(t*9.))

func sync(w) -> void:
	var d = w.disasters
	var kind:String = d.kind
	visible = kind in ["earthquake","lightning","volcano"]
	if not visible: return
	if _kind!=kind:
		if _groups.has(_kind): _groups[_kind].hide()
		_kind = kind
		if not _groups.has(kind):
			var group := Node3D.new()
			_groups[kind] = group
			add_child(group)
			match kind:
				"earthquake": _quake_mesh(group)
				"lightning": _storm_mesh(group)
				"volcano": _eruption_mesh(group)
		_groups[kind].show()
	var r:float = d.radius
	var t:float = d.age
	position = Vector3(d.center.x,0,d.center.y)
	var fade := smoothstep(0.,.54,d.duration-t)
	var onset := smoothstep(-.25,.44,t)
	var progress := fposmod(t*.96,1.)
	_rim.scale = Vector3(r,1,r)
	_rim.material_override.albedo_color = Color("ffb944") if t<0. else Color("ff563c")
	var sweep := r*(.15+.80*(1.-progress if t<0. else progress))
	_ripple.scale = Vector3(sweep,1.,sweep)
	_ripple.position.y = .16
	_ripple.material_override.albedo_color = Color("ffe3a5") if t<0. else Color("ffac63")
	match kind:
		"earthquake": _quake(t,r,fade*onset)
		"lightning": _storm(t,fade*smoothstep(-3.,-1.,t))
		"volcano": _eruption(t,fade*smoothstep(-1.6,.6,t))

extends Node3D
## A hand-shaped plank boat. The caller controls heading and translation.
## All local motion uses simulation time, so stopping the world stops the wake.
const FEET := Vector3(0,.35,1.)
const RED := Color("bb3926")
const GOLD := Color("f9bd48")
const BLUE := Color("068587")
const TEAK := Color("71311d")
const ROPE := Color("eed08c")
var hull := Node3D.new()
var rig := Node3D.new()
var oars := []
var canvas := ShaderMaterial.new()
var foam := ShaderMaterial.new()
var wake := MeshInstance3D.new()
var _st := SurfaceTool.new()

func setup() -> void:
	if hull.get_parent()!=null: return
	add_child(hull)
	hull.add_child(rig)
	rig.position.z = -.63
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_planking()
	_mast()
	_finish(hull)
	for side in [-1.,1.]:
		_oar(side)
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var yard := Vector3(1.78,2.03,0.)
	_rod(Vector3(0,3.12,0)-yard,Vector3(0,3.12,0)+yard*.8,.042,TEAK)
	_rod(Vector3(0,3.12,0)+yard*.76,Vector3(0,3.12,0)+yard*.82,.05,GOLD)
	_rod(Vector3(-1.68,1.21,0),Vector3(1.76,1.09,0),.025,TEAK)
	_finish(rig)
	_canvas()
	_wake()
	animate(0.,0.,0.)

# Static pieces are batched by moving part. Hard normals emphasize the planks.
func _finish(parent:Node3D) -> void:
	_st.generate_normals()
	var part := MeshInstance3D.new()
	part.mesh = _st.commit()
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = .71
	part.material_override = mat
	parent.add_child(part)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color) -> void:
	_st.set_color(tint)
	for vertex in [a,b,c,a,c,d]: _st.add_vertex(vertex)

func _rod(a:Vector3,b:Vector3,r:float,tint:Color,end:=-1.) -> void:
	var axis := (b-a).normalized()
	var x := axis.cross(Vector3.UP if absf(axis.y)<.95 else Vector3.RIGHT).normalized()
	var y := x.cross(axis)
	var s := r if end<0. else end
	var prev := x
	for i in range(1,9):
		var ray := x*cos(i*TAU/8.) + y*sin(i*TAU/8.)
		_quad(a+prev*r,a+ray*r,b+ray*s,b+prev*s,tint)
		prev = ray

func _rail(t:float,side:float) -> Vector3:
	var u := absf(t)
	return Vector3(side*(.843-.802*pow(u,2.35)),.56+.45*pow(u,4.)-.07*t,2.45*t)

func _planking() -> void:
	# Section contours run from keel to gunwale and down to the inner floor.
	var colors := [TEAK,Color("a74c25"),BLUE,GOLD,RED,GOLD,TEAK,Color("ba6c32")]
	var widths := [.08,.66,.94,.962,.976,.987,1.,.91,.85]
	var levels := [-.4,-.2,.14,.21,.25,.30,.35,.35,.02]
	var previous := []
	for i in range(-16,17):
		var t := i/16.
		var end := _rail(t,1.)
		var section := []
		for j in widths.size():
			section.append(Vector3(end.x*widths[j],end.y-.35+levels[j],end.z))
		if not previous.is_empty():
			for side in [-1.,1.]:
				var mirror := Vector3(side,1,1)
				for j in colors.size():
					_quad(previous[j]*mirror,section[j]*mirror,section[j+1]*mirror,previous[j+1]*mirror,colors[j])
			var a:Vector3 = previous[8]
			var b:Vector3 = section[8]
			var deck := Color("bf753c") if i%2 else Color("d8924b")
			var h0 := maxf(.35,a.y)
			var h1 := maxf(.35,b.y)
			_quad(Vector3(-a.x,h0,a.z),Vector3(a.x,h0,a.z),Vector3(b.x,h1,b.z),Vector3(-b.x,h1,b.z),deck)
		previous = section
	# Raised ends and brass collars on the carved posts.
	for side in [-1.,1.]:
		var a := _rail(side,0.)-Vector3.UP*.51
		var b := a+Vector3(0,.83,side*.15)
		_rod(a,b,.095,TEAK,.057)
		_rod(a.lerp(b,.66),a.lerp(b,.75),.093,GOLD)
		_rod(b,b+Vector3.UP*.12,.12,RED,.085)
		_rod(b+Vector3.UP*.12,b+Vector3.UP*.26,.085,GOLD,0.)
		for j in range(-12,13,3):
			var rail := _rail(j/16.,side)
			_rod(rail-Vector3.UP*.054,rail+Vector3.UP*.033,.044,GOLD)
			_rod(rail+Vector3.UP*.033,rail+Vector3.UP*.045,.044,RED,0.)
	# Walker's mat, with a narrow woven border.
	for i in 3:
		var w := .48-i*.035
		var z := .42+i*.035
		var y := .353+i*.003
		_quad(Vector3(-w,y,z),Vector3(w,y,z),Vector3(w,y,2.-z),Vector3(-w,y,2.-z),[RED,GOLD,BLUE][i])

func _mast() -> void:
	var base := rig.position
	_rod(base+Vector3.UP*.31,base+Vector3.UP*3.93,.078,TEAK,.043)
	for y in [.38,.52,2.88,3.02,3.21,3.75,3.85]:
		var a:Vector3 = base+Vector3.UP*y
		_rod(a,a+Vector3.UP*.058,.09 if y<1. else .064,GOLD)
	_rod(base+Vector3.UP*3.93,base+Vector3.UP*4.12,.077,GOLD,0.)
	for side in [-1.,1.]:
		_rod(_rail(.08,side),base+Vector3.UP*3.73,.009,ROPE)
	_rod(_rail(-1.,0.),base+Vector3.UP*3.73,.012,ROPE)

func _oar(side:float) -> void:
	var pin := Node3D.new()
	pin.position = _rail(.15,side)
	hull.add_child(pin)
	oars.append(pin)
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var axis := Vector3(side,0,0)
	_rod(-axis*.43,axis*1.30,.031,TEAK)
	_rod(-axis*.43,-axis*.19,.035,ROPE)
	_rod(-axis*.09,axis*.09,.045,GOLD)
	var across := Vector3(0,.10,.075)
	for face in [-1.,1.]:
		var offset:Vector3 = Vector3.UP*.014*face
		_quad(axis*1.08-across*.21+offset,axis*1.08+across*.21+offset,axis*1.42+across+offset,axis*1.42-across+offset,Color("ce7131"))
		_quad(axis*1.42-across+offset,axis*1.42+across+offset,axis*1.95+across*.55+offset,axis*1.95-across*.55+offset,RED)
		_quad(axis*1.95-across*.55+offset,axis*1.95+across*.55+offset,axis*2.+across*.5+offset,axis*2.-across*.5+offset,GOLD)
	_finish(pin)

func _canvas() -> void:
	# A barycentric lattice keeps the cloth pinned at all three edges.
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := Vector3(-1.68,1.21,0.)
	var b := Vector3(1.31,4.61,0.)
	var c := Vector3(1.76,1.09,0.)
	const N := 28
	for row in N:
		for col in N-row:
			var offsets := [Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN]
			if row+col<N-1: offsets.append_array([Vector2.DOWN,Vector2.RIGHT,Vector2.ONE])
			for shift in offsets:
				var uv:Vector2 = (Vector2(col,row)+shift)/N
				mesh.set_uv(uv)
				mesh.add_vertex(a*(1.-uv.x-uv.y)+b*uv.x+c*uv.y)
	mesh.generate_normals()
	var cloth := MeshInstance3D.new()
	cloth.mesh = mesh.commit()
	cloth.extra_cull_margin = .75
	canvas.shader = Shader.new()
	canvas.shader.code = """
shader_type spatial;
render_mode cull_disabled;
uniform float clock;
uniform float gust;
varying vec2 fabric;
void vertex(){
	fabric=VERTEX.xy;
	float taut=27.*UV.x*UV.y*(1.-UV.x-UV.y);
	float folds=sin(UV.x*25.+clock*3.+UV.y*5.)*.045+sin(UV.y*32.-clock*4.)*.018;
	VERTEX.z-=taut*(gust+folds);
}
void fragment(){
	float hem=min(1.-UV.x-UV.y,min(UV.x,UV.y));
	vec3 cream=vec3(1.,.80,.43);
	vec3 red=vec3(.71,.065,.017);
	vec3 gold=vec3(1.,.52,.046);
	vec3 blue=vec3(.014,.238,.22);
	vec3 ink=mix(cream,vec3(.98,.39,.055),step(.5,fract(UV.x*5.+.25)));
	vec2 p=(fabric-vec2(.81,2.40))*1.27;
	float r=length(p);
	float angle=atan(p.y,p.x);
	if(r<.67) ink=blue;
	if(abs(r-.655)<.021 || abs(r-.595)<.009) ink=gold;
	if(r<.41+.14*cos(12.*angle)) ink=cream;
	if(r<.32+.10*cos(12.*angle)) ink=red;
	if(r<.226) ink=gold;
	if(r<.159) ink=blue;
	if(hem<.067) ink=red;
	if(hem<.033) ink=gold;
	if(hem<.018) ink=blue;
	vec3 n=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	NORMAL=faceforward(n,-VIEW,n);
	ALBEDO=ink;
	EMISSION=ink*.32;
	ROUGHNESS=.84;
}
"""
	cloth.material_override = canvas
	rig.add_child(cloth)

func _wake() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(8.,11.)
	wake.mesh = plane
	wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wake.position = Vector3(0,.035,3.3)
	foam.shader = Shader.new()
	foam.shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float clock;
uniform float drive;
float salt(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float foam(vec2 p){
	vec2 a=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(salt(a),salt(a+vec2(1.,0.)),f.x),
		mix(salt(a+vec2(0.,1.)),salt(a+vec2(1.)),f.x),f.y);
}
void fragment(){
	float x=abs(UV.x-.5)*8.;
	float z=UV.y*11.;
	vec2 p=vec2(UV.x*8.,z-clock*3.);
	float pulse=smoothstep(.30,.74,.61*foam(p*5.2)+.39*foam(p*12.3+clock));
	float edge=abs(x-(.36*z+.15*sin(1.4*z)+.085*pulse));
	float bow=1.-smoothstep(.02,.20+.045*z,edge);
	float wash=(1.-smoothstep(.18,1.5,x))*smoothstep(3.,4.7,z);
	ALPHA=(.11+.82*pulse)*drive*max(bow,wash)*(1.-smoothstep(4.,10.,z))*smoothstep(.0,.6,z);
	ALBEDO=mix(vec3(.35,.84,.81),vec3(.91,1.,.98),pulse);
}
"""
	wake.material_override = foam
	add_child(wake)

func animate(elapsed:float,speed:float,wind_relative:float) -> void:
	var drive := clampf(absf(speed)/8.,0.,1.)
	var wind := sin(wind_relative)
	hull.rotation = Vector3(.022*sin(elapsed*1.65),0.,.028*sin(elapsed*2.1)+.029*wind)
	hull.position = FEET-hull.basis*FEET
	rig.rotation.y = .46+.23*wind+.035*sin(elapsed*.9)
	for i in 2:
		var side := -1. if i==0 else 1.
		var beat := elapsed*3.2
		oars[i].rotation = Vector3(0,side*(.30+.42*drive*cos(beat)),-side*(.24+.17*drive*sin(beat)))
	canvas.set_shader_parameter("clock",elapsed)
	canvas.set_shader_parameter("gust",.22+.17*drive+.07*cos(wind_relative))
	wake.visible = drive>.01
	foam.set_shader_parameter("drive",sqrt(drive))
	foam.set_shader_parameter("clock",elapsed)

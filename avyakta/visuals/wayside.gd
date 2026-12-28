extends Node3D
## The four waystations mirror island cultures. Figures are visual storytellers
## and never add agents or consume random numbers in the island simulation.
var library := {}
var blocks := []
var living := preload("res://visuals/living.gd").new()
var tellers := []
var flames := []
var flags := []
var groves := preload("res://visuals/groves.gd").new()
var model := preload("res://visuals/avatar.gd").new()
var bell := AudioStreamPlayer.new()
var time := 0.

func place(kind:String,p:Vector3,scale_:float=1.,angle:float=0.,radius:float=0.) -> Node3D:
	var node:Node3D = library[kind].instantiate()
	for part in node.find_children("*","MeshInstance3D",true,false):
		for j in part.mesh.get_surface_count():
			part.mesh.surface_get_material(j).vertex_color_use_as_albedo = true
	add_child(node)
	node.position = p
	node.scale *= scale_
	node.rotation.y = angle
	if radius>0: blocks.append(Vector3(p.x,p.z,radius))
	return node

func _shape(mesh:Mesh,p:Vector3,color:Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	m.material_override = mat
	m.mesh = mesh
	m.position = p
	add_child(m)
	return m

func _paving(center:Vector3,tint:Color) -> void:
	for i in 4:
		var roundel := CylinderMesh.new()
		roundel.radial_segments = 32
		roundel.top_radius = [6.4,6.2,4.85,4.72][i]
		roundel.bottom_radius = roundel.top_radius
		roundel.height = .12
		_shape(roundel,center+Vector3.UP*(-.05+i*.012),[tint,Color("b68561"),Color("ffd276"),Color("d4a778")][i])
	for i in 16:
		var petal := BoxMesh.new()
		petal.size = Vector3(.38,.035,1.27)
		var a := TAU*i/16
		var mark := _shape(petal,center+Vector3(sin(a)*5.46,.037,cos(a)*5.46),tint)
		mark.rotation.y = a+.36

func _flag(p:Vector3,tint:Color,side:float) -> void:
	var pole := CylinderMesh.new()
	pole.top_radius = .055
	pole.bottom_radius = .095
	pole.height = 5.
	_shape(pole,p+Vector3.UP*2.5,Color("99542f"))
	blocks.append(Vector3(p.x,p.z,.39))
	var cloth := PlaneMesh.new()
	cloth.orientation = PlaneMesh.FACE_Z
	cloth.size = Vector2(1.46,2.55)
	cloth.subdivide_width = 12
	cloth.subdivide_depth = 20
	var banner := _shape(cloth,p+Vector3(side*.73,3.6,0.),tint)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://visuals/pennant.gdshader")
	mat.set_shader_parameter("color",tint)
	mat.set_shader_parameter("side",side)
	banner.material_override = mat
	flags.append(mat)

func setup(t,scene) -> void:
	library = scene.island.library.duplicate()
	for kind in ["cedar","diya","torana"]:
		library[kind] = load("res://assets/models/%s.glb"%kind)
	for i in 4:
		var site:Vector2 = t.ports[i]
		var c := Vector3(site.x,t.floor_at(site),site.y)
		var region:Dictionary = scene.world.society.regions[i]
		_paving(c,region.color)
		var main:String = ["tree","watchtower","hall","shrine"][i]
		place(main,c+Vector3(0,0,-10),[1.45,1.36,1.22,.78][i],0.,[1.7,2.2,3.9,5.3][i])
		for side in [-1.,1.]:
			_flag(c+Vector3(side*4.5,0,-1),region.color,side)
			place("hut",c+Vector3(side*11,0,1.),1.,-side*1.18,2.)
			place("diya",c+Vector3(side*3.4,0,4.),.8,0.,.45)
			for j in 3:
				place("cedar" if i%2 else "tree",c+Vector3(side*(8.+j*4),0,-8.-(j%2)*5),.86+.13*j,j,.94)
			for j in 5:
				place("lotus",c+Vector3(side*(5.+.74*j),.05,-3.-.18*j),.52,j)
		place("diya",c,1.,0.,.63)
		var flame := place("lotus",c+Vector3.UP*2.23,.74)
		var light := OmniLight3D.new()
		light.light_color = Color("ffcc67")
		light.light_energy = 4.
		light.omni_range = 7.
		flame.add_child(light)
		flames.append(flame)
		var person := place(["human_braid","human_wrap","human","human_braid"][i],c+Vector3(-1.85,.05,.1),1.,.31,.54)
		living.setup(person,i+3)
		tellers.append(person)
	var gate:Vector2 = t.valley_site
	place("torana",Vector3(gate.x,t.floor_at(gate),gate.y))
	for sign_ in [-1.,1.]:
		blocks.append(Vector3(gate.x+sign_*3.75,gate.y,1.3))
	add_child(groves)
	groves.setup(t,library,t.sites)
	add_child(model)
	model.setup(self)
	bell.stream = preload("res://assets/sound/bell.wav")
	bell.volume_db = -12.
	add_child(bell)

func resolve(p:Vector2) -> Vector2:
	p = groves.resolve(p)
	for b in blocks:
		var center := Vector2(b.x,b.y)
		var d := p-center
		if d.length_squared()<b.z*b.z:
			p = center+(Vector2.DOWN if d.is_zero_approx() else d.normalized())*b.z
	return p.clamp(Vector2(-7999,-7999),Vector2(7999,7999))

func sync(elapsed:float,dt:float,stories:Dictionary) -> void:
	for i in 4:
		living.update(tellers[i],{"age":.41,"lifespan":1.},dt,false)
		flames[i].visible = stories.has(i+1)
		flames[i].rotation.y = elapsed*.55
	for flag in flags: flag.set_shader_parameter("clock",elapsed)

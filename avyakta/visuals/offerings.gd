extends Node3D
var flowers := []
func sync(w) -> void:
	while flowers.size()<w.gifts.lotuses.size():
		var bloom:Node3D = get_parent().place("lotus",Vector3.ZERO,.95)
		bloom.reparent(self,false)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("ffc247")
		mat.emission_enabled = true
		mat.emission = Color("ff780a")
		for i in 4:
			var fruit := MeshInstance3D.new()
			var shape := SphereMesh.new()
			shape.radius = .14
			shape.height = .30
			fruit.mesh = shape
			fruit.material_override = mat
			fruit.position = Vector3(cos(i*PI/2)*.21,.43,sin(i*PI/2)*.21)
			bloom.add_child(fruit)
			bloom.set_meta("fruit%d"%i,fruit)
		flowers.append(bloom)
	for i in flowers.size():
		var bloom:Node3D = flowers[i]
		bloom.visible = i<w.gifts.lotuses.size()
		if not bloom.visible: continue
		var p:Vector2 = w.gifts.lotuses[i].pos
		bloom.position = Vector3(p.x,w.geology.height(p)+.48+.08*sin(w.elapsed*2),p.y)
		bloom.rotation.y = w.elapsed*.65
		for j in 4: bloom.get_meta("fruit%d"%j).visible = j<w.gifts.lotuses[i].fruit

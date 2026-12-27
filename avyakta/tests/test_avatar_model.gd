extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var island := preload("res://visuals/island.gd").new()
	root.add_child(island)
	island.library.human = load("res://assets/models/human.glb")
	var actor := preload("res://visuals/avatar.gd").new()
	island.add_child(actor)
	actor.position = Vector3(2,0,-5)
	actor.setup(island)
	assert(actor._body.position.is_zero_approx())
	actor.manifest()
	assert(actor._light.visible and actor._ripple.visible)
	for i in 20:
		actor.animate(.1,true,true,false)
	assert(actor._body.get_meta("motion").current_animation == "Walk")
	assert(not actor._light.visible and not actor._ripple.visible)
	assert(actor._halo.mesh.get_surface_count() == 1)
	actor.animate(.1,false,false,true)
	assert(not actor._halo.is_visible_in_tree() and not actor._body.is_visible_in_tree())
	actor.animate(.1,false,false,false)
	assert(actor._body.get_meta("motion").current_animation == "Idle")
	assert(actor._body.is_visible_in_tree())
	assert(actor.position == Vector3(2,0,-5))
	print("PASS avatar reveal, rig animation, third-person restoration, caller transform")
	quit()

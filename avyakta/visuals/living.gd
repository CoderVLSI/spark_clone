extends RefCounted
## Animation and clothing for the animated human and deer scenes.
## The caller drives root position, orientation and age-dependent height.
const FABRIC := ["ff992e", "169586", "d94733", "f7dc8d", "3a73ab", "b04568", "e7c27a", "805196"]
const SASH := ["a0252d", "fff0bd", "28486c", "ba4b23", "ffb638", "50c3b5", "8b282e", "ed9036"]
const SKIN := ["a85634", "86452e", "b86a40", "ce8255", "91462a"]

func setup(actor: Node3D, id: int) -> void:
	var player := actor.find_child("AnimationPlayer", true, false) as AnimationPlayer
	actor.set_meta("motion", player)
	for clip in [&"Walk", &"Idle"]:
		player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	player.play(&"Idle")
	player.seek(fposmod(id * .683, player.current_animation_length), true)
	# Never tint a shared mesh. Only per-instance surface overrides change.
	for part in actor.find_children("*", "MeshInstance3D", true, false):
		for index in part.mesh.get_surface_count():
			var source: StandardMaterial3D = part.mesh.surface_get_material(index)
			var tag := source.resource_name
			if tag in ["Attire", "Mantle", "Locks", "Skin"]:
				var paint := source.duplicate() as StandardMaterial3D
				part.set_surface_override_material(index, paint)
				actor.set_meta(tag, paint)
	if actor.has_meta("Attire"):
		var skeleton: Skeleton3D
		for candidate in actor.find_children("*","Skeleton3D",true,false):
			skeleton = candidate
			break
		if skeleton != null:
			actor.set_meta("skeleton",skeleton)
			actor.set_meta("head_bone",skeleton.find_bone("Head"))
		actor.set_meta("identity", id)
		actor.set_meta("life_number", -1)
		_style(actor, 1)

func _style(actor: Node3D, life: int) -> void:
	var seed_id: int = actor.get_meta("identity") + (life-1)*3
	var i := posmod(seed_id, FABRIC.size())
	actor.get_meta("Attire").albedo_color = Color(FABRIC[i])
	actor.get_meta("Mantle").albedo_color = Color(SASH[i])
	actor.get_meta("Skin").albedo_color = Color(SKIN[posmod(seed_id*3, SKIN.size())])
	actor.set_meta("life_number", life)

func update(actor: Node3D, a: Dictionary, dt: float, moving: bool) -> void:
	var player: AnimationPlayer = actor.get_meta("motion")
	var clip := &"Walk" if moving else &"Idle"
	if player.current_animation != clip:
		player.play(clip, .18)
	var rate := 1.0
	if actor.has_meta("Attire"):
		var life := int(a.get("life", 1))
		if actor.get_meta("life_number") != life:
			_style(actor, life)
		var age := float(a.get("age", 0.0)) / maxf(float(a.get("lifespan", 1.0)), .001)
		# The caller sets body height. Younger residents have a larger head
		# relative to that height. Bone pose is local to this actor's rig.
		var youth := 1. - smoothstep(.08,.31,age)
		var head: int = actor.get_meta("head_bone",-1)
		if head>=0:
			var skeleton: Skeleton3D = actor.get_meta("skeleton")
			var desired := Vector3.ONE*(1.+.23*youth)
			if not skeleton.get_bone_pose_scale(head).is_equal_approx(desired):
				skeleton.set_bone_pose_scale(head,desired)
		var elder := smoothstep(.62, .97, age)
		actor.get_meta("Locks").albedo_color = Color("231925").lerp(Color("e6deb8"), elder)
		rate = 1.2 - .23 * smoothstep(0, .31, age) - elder * .15
		if moving and a.get("action", "") == "flee":
			rate *= 1.47
	player.speed_scale = lerpf(player.speed_scale, rate, clampf(dt*9, 0, 1)) if dt > 0 else 0.0

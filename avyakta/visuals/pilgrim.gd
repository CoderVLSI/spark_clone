extends RefCounted
## Body and camera controller. No references back to the owning scene.
const BODY_RADIUS := .25
const SHORE := 46.5
const MOUSE_GAIN := .0028
const TEMPLE := Vector2(0,-8)
var model
var shore_exit := Vector2.ZERO
var display := preload("res://visuals/presence.gd").new()
var first_person := false
var yaw := 0.
var pitch := -.085
var flight_pos := Vector3.ZERO
var _saved_pitch := 0.
var _saved_yaw := 0.
var _saved_mouse := Input.MOUSE_MODE_VISIBLE
var _last_fov := 0.
var _blocks: Array[Dictionary] = []
var _count := -1

func setup(scene) -> void:
	scene.hud.add_child(display)
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	display.hide()

func _bind(scene) -> void:
	if is_instance_valid(model) and model.get_parent() == scene.island:
		return
	if is_instance_valid(model):
		model.queue_free()
	model = preload("res://visuals/avatar.gd").new()
	scene.island.add_child(model)
	model.setup(scene.island)
	_count = -1

func enter(scene) -> void:
	if scene.terrain.visible:
		scene.toggle_world()
	_bind(scene)
	display.world = scene.world
	display.flying = false
	display.show()
	display.tell("M opens the regional chart. Press B for the Mandakini valley.")
	_saved_mouse = Input.mouse_mode
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_last_fov = scene.cam.fov
	first_person = false
	yaw = atan2(-scene.world.avatar.facing.x,-scene.world.avatar.facing.y)
	pitch = -.085
	model.show()
	model.dress(scene.world.avatar.journey.get("palette",0))
	model.manifest()
	update(scene,0.)

func leave(scene) -> void:
	if scene.terrain.visible:
		scene.toggle_world()
	display.flying = false
	display.hide()
	display.world = null
	if is_instance_valid(model):
		model.hide()
	scene.cam.fov = _last_fov
	Input.mouse_mode = _saved_mouse

func _toggle_flight(scene) -> void:
	scene.toggle_world()
	display.flying = scene.terrain.visible
	if display.flying:
		_saved_yaw = yaw
		_saved_pitch = pitch
		pitch = -.42
		var p: Vector2 = scene.world.avatar.pos
		flight_pos = Vector3(p.x,475.,p.y)
		display.tell("Your body rests here. Rise with E, descend with Q, return with G.")
	else:
		yaw = _saved_yaw
		pitch = _saved_pitch
		display.tell("Back in your body.")
	update(scene,0.)

func handle(scene,e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		yaw = wrapf(yaw-e.relative.x*MOUSE_GAIN,-PI,PI)
		pitch = clampf(pitch-e.relative.y*MOUSE_GAIN,-1.48,1.38)
		return
	if not e is InputEventKey or not e.pressed or e.echo:
		return
	match e.keycode:
		KEY_H:
			display.visible = not display.visible
			return
		KEY_G:
			_toggle_flight(scene)
			return
	if scene.terrain.visible:
		return
	var w = scene.world
	var a = w.avatar
	if scene.stopped and e.keycode in [KEY_E,KEY_Q,KEY_F]:
		display.tell("Press Space to resume before acting.")
		return
	match e.keycode:
		KEY_V:
			first_person = not first_person
			update(scene,0.)
		KEY_T: display.tell(a.listen(w),9.)
		KEY_E: display.tell(a.gather(w))
		KEY_Q: display.tell(a.eat())
		KEY_F: display.tell(a.give(w))

# Building sites only change when the island is rebuilt or its settlements grow.
func _build_colliders(island) -> void:
	var count:int = island.buildings.size()+100*(island.towns.structures.size() if island.towns else 0)
	if _count == count:
		return
	_count = count
	_blocks.clear()
	_blocks.append({"center":TEMPLE,"half":Vector2(6,6),"yaw":0.})
	_blocks.append({"center":Vector2(0,-1),"half":Vector2(5,1.11),"yaw":0.})
	if island.towns:
		for obj in island.towns.structures:
			if obj.has_meta("half"):
				_blocks.append({"center":Vector2(obj.position.x,obj.position.z),"half":Vector2.ONE*obj.get_meta("half"),"yaw":obj.rotation.y})
	for key in island.buildings:
		var node: Node3D = island.buildings[key]
		var half := Vector2(1.45,1.45)
		if str(key).ends_with("0"):
			half = Vector2(1.77,1.77)
		elif str(key).ends_with("1"):
			half = Vector2(3.,3.4)
		_blocks.append({"center":Vector2(node.position.x,node.position.z),
			"half":half*node.scale.x,"yaw":node.rotation.y})

func _outside(p: Vector2, center: Vector2, radius: float) -> Vector2:
	var d := p-center
	if d.length_squared() >= radius*radius:
		return p
	return center + (Vector2.DOWN if d.is_zero_approx() else d.normalized())*radius

func _resolve(world,p: Vector2) -> Vector2:
	p = _outside(p,TEMPLE,6.6)
	for block in _blocks:
		var q := (p-Vector2(block.center)).rotated(block.yaw)
		var extent: Vector2 = block.half + Vector2.ONE*BODY_RADIUS
		var depth := extent-q.abs()
		if depth.x<=0 or depth.y<=0:
			continue
		if depth.x < depth.y:
			q.x = extent.x if q.x>=0 else -extent.x
		else:
			q.y = extent.y if q.y>=0 else -extent.y
		p = block.center + q.rotated(-block.yaw)
	for tree in world.trees:
		p = _outside(p,tree,1.16)
	return p

func _step(world, displacement: Vector2) -> void:
	var a = world.avatar
	var n := maxi(1,ceili(displacement.length()/.2))
	for i in n:
		var p: Vector2 = a.pos+displacement/n
		# Secondary passes handle sliding along intersecting obstacles.
		for j in 3:
			var free := _resolve(world,p)
			if free.length()>SHORE+.0001: shore_exit = free
			var q := free.limit_length(SHORE)
			if p.is_equal_approx(q):
				break
			p = q
		a.pos = p

func _move_input() -> Vector2:
	var x := int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A))
	var y := int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W))
	return Vector2(x,y).normalized().rotated(-yaw)

func _look() -> Vector3:
	return Vector3(-sin(yaw)*cos(pitch),sin(pitch),-cos(yaw)*cos(pitch))

func _camera(scene) -> void:
	var look := _look()
	var target: Vector3 = model.position+Vector3.UP*1.39
	var distance := 0.
	if not first_person:
		# Shorten the orbit before it crosses a wall, trunk or ground.
		for i in range(1,25):
			var probe := target-look*(.2*i)
			var p := Vector2(probe.x,probe.z)
			if probe.y < .25+scene.world.geology.height(p) or not p.is_equal_approx(_resolve(scene.world,p)):
				break
			distance = .2*i
	var inside := distance < 1.05
	scene.cam.fov = 76 if inside else 62
	scene.cam.position = model.position + Vector3.UP*1.58 if inside else target-look*distance
	scene.cam.position += scene.island.position
	scene.cam.look_at(scene.cam.position+look)
	display.first_person = inside

func _fly(scene,dt: float) -> void:
	var terrain = scene.terrain
	var rise := int(Input.is_key_pressed(KEY_E))-int(Input.is_key_pressed(KEY_Q))
	var move := _move_input()
	var speed := 1050. if Input.is_key_pressed(KEY_SHIFT) else 320.
	flight_pos += Vector3(move.x,rise,move.y).normalized()*speed*dt
	var limit: float = terrain.HALF-80.
	var p := Vector2(flight_pos.x,flight_pos.z).clamp(-Vector2.ONE*limit,Vector2.ONE*limit)
	# Sample the mesh's actual surrounding vertices for clearance over sharp ridges.
	var safe := 110.
	for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.ONE]:
		var tile := (p/float(terrain.SPACING)).floor()+Vector2(corner)
		safe = maxf(safe,terrain.altitude(tile*terrain.SPACING)+95.)
	flight_pos = Vector3(p.x,clampf(flight_pos.y,safe,4800.),p.y)
	scene.cam.fov = 75
	scene.cam.position = flight_pos
	scene.cam.look_at(flight_pos+_look()*100)
	# Cartographic markers at survey zoom would obscure low-altitude flight.
	var survey_range: float = terrain.range_m
	terrain.range_m = maxf(700.,flight_pos.y)
	terrain.update_routes(scene.world)
	terrain.range_m = survey_range
	display.location = p
	display.altitude = flight_pos.y

func update(scene,dt: float) -> void:
	_bind(scene)
	var w = scene.world
	var a = w.avatar
	display.world = w
	display.paused = scene.stopped
	display.flying = scene.terrain.visible
	if display.flying:
		_fly(scene,dt)
	else:
		_build_colliders(scene.island)
		var move := _move_input()
		var run := Input.is_key_pressed(KEY_SHIFT)
		var before: Vector2 = a.pos
		shore_exit = Vector2.ZERO
		if dt>0:
			_step(w,move*dt*(6.4 if run else 3.4)*w.geology.speed_factor(a.pos)*w.civilization.road_factor(a.pos))
			a.facing = Vector2.UP.rotated(-yaw)
		var life: int = a.lives
		var feedback: String = a.tick(w,dt)
		if feedback:
			display.tell(feedback,4.)
		var moving := before.distance_squared_to(a.pos)>.000001
		if a.lives != life:
			model.manifest()
			shore_exit = Vector2.ZERO
			yaw = 0.
			pitch = -.085
			moving = false
		model.position = Vector3(a.pos.x,w.geology.height(a.pos),a.pos.y)
		model.rotation.y = yaw+PI
		_camera(scene)
		model.animate(dt,moving,run,display.first_person)
	display.heading = yaw
	display.queue_redraw()

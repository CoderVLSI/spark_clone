extends RefCounted
## The island body rests during a pilgrimage. Only plain journey data is saved.
const Valley = preload("res://visuals/valley.gd")
const WATCH := Vector2(42,-39)
const PLACES := ["Temple","Cave","Fort"]
var valley: Valley
var active := false
var state := {}
var panel := Label.new()
var guide := Label.new()
var yaw := -.1
var pitch := -.07
var first := false
var mode := ""
var notice := ""
var until := 0
var cooldown := 0.

func setup(scene) -> void:
	scene.panel(panel,Vector2(28,26),18)
	scene.panel(guide,Vector2(28,-91),16)
	guide.anchor_top = 1
	guide.anchor_bottom = 1
	panel.hide()
	guide.hide()

func prepare(scene) -> void:
	if valley == null:
		valley = Valley.new()
		scene.add_child(valley)
		valley.build(scene.island)
		valley.position = Vector3(scene.terrain.valley_site.x,scene.terrain.VALLEY_BASE,scene.terrain.valley_site.y)
		valley.current.stream_paused = true
		valley.hide()
	state = scene.world.avatar.journey
	state.merge({"pos":Valley.SPAWN,"built":false,"taken":[],"lit":[],"guard":3,"enemy":WATCH,"strength":1.})

func enter(scene) -> void:
	prepare(scene)
	active = true
	valley.daylight.show()
	scene.island.hide()
	scene.island.process_mode = Node.PROCESS_MODE_DISABLED
	scene.pilgrim.display.hide()
	scene.cam.environment = valley.env
	valley.show()
	valley.current.stream_paused = scene.stopped
	valley.process_mode = Node.PROCESS_MODE_INHERIT
	valley.model.dress(state.get("palette",0))
	valley.model.manifest()
	panel.show()
	guide.show()
	update(scene,0.)

func leave(scene) -> void:
	active = false
	valley.hide()
	valley.bell.stop()
	valley.current.stream_paused = true
	valley.process_mode = Node.PROCESS_MODE_DISABLED
	scene.cam.environment = null
	scene.island.process_mode = Node.PROCESS_MODE_INHERIT
	scene.island.show()
	scene.island.sync(scene.world,1.)
	scene.pilgrim.display.show()
	scene.pilgrim.update(scene,0.)
	panel.hide()
	guide.hide()

func tell(line:String) -> void:
	notice = line
	until = Time.get_ticks_msec()+2400

func handle(scene,e:InputEvent) -> void:
	if e is InputEventMouseMotion:
		yaw = wrapf(yaw-e.relative.x*.0028,-PI,PI)
		pitch = clampf(pitch-e.relative.y*.0028,-1.35,1.38)
	if not e is InputEventKey or not e.pressed or e.echo: return
	match e.keycode:
		KEY_V: first = not first
		KEY_H:
			panel.visible = not panel.visible
			guide.visible = panel.visible
		KEY_G:
			leave(scene)
			scene.pilgrim._toggle_flight(scene)
			return
		KEY_E,KEY_F:
			if scene.stopped:
				tell("Press Space to resume.")
			elif e.keycode==KEY_E:
				_interact()
			elif valley.pulse<=0.:
				valley.pulse = .55
				valley.pulse_at = valley.model.position+Vector3.UP
				if state.guard>0 and state.pos.distance_to(state.enemy)<6.:
					state.guard -= 1
					tell("The guardian dissolves." if state.guard==0 else "Guardian   ·   %d pulses remain"%state.guard)
	update(scene,0.)

func _bank() -> Vector2:
	return Vector2(9. if state.pos.x>0 else -9.,8.)

func _interact() -> void:
	var p:Vector2 = state.pos
	if not state.built and p.distance_to(_bank())<3.:
		if state.taken.size()<3:
			tell("Gather three bundles of wood first.")
		else:
			state.built = true
			tell("The bridge is open. Light the three lamps.")
		return
	if not state.built and state.taken.size()<3:
		for i in Valley.OFFERINGS.size():
			if i not in state.taken and p.distance_to(Valley.OFFERINGS[i])<3.:
				state.taken.append(i)
				tell("Gathered cedar   ·   %d / 3"%state.taken.size())
				return
	for i in Valley.LAMPS.size():
		if i not in state.lit and p.distance_to(Valley.LAMPS[i])<3.:
			if i==1 and state.guard>0:
				tell("Use F near the guardian to free this lamp.")
				return
			state.lit.append(i)
			valley.bell.pitch_scale = [1.,1.25,1.5][state.lit.size()-1]
			valley.bell.play()
			state.strength = 1.
			tell(PLACES[i]+" lamp lit. Your strength returns.")
			return
	tell("Move closer to a bundle, crossing or unlit lamp.")

func _goal() -> String:
	var p:Vector2 = state.pos
	var target:Vector2
	var title:String
	var nearest := INF
	if not state.built:
		if state.taken.size()<3:
			title = "E   Gather cedar   %d / 3"%state.taken.size()
			for i in Valley.OFFERINGS.size():
				if i in state.taken: continue
				var gap := p.distance_to(Valley.OFFERINGS[i])
				if gap<nearest:
					target = Valley.OFFERINGS[i]
					nearest = gap
		else:
			title = "E   Build the bridge"
			target = _bank()
	elif state.lit.size()<3:
		for i in Valley.LAMPS.size():
			if i in state.lit: continue
			var gap := p.distance_to(Valley.LAMPS[i])
			if gap<nearest:
				nearest = gap
				title = "E   Light the "+PLACES[i].to_lower()+" lamp"
				target = Valley.LAMPS[i]
	else:
		return "All three flames burn as one. The valley is yours to explore."
	if state.guard>0 and p.distance_to(state.enemy)<15.:
		title = "F   Pulse within 6 m   ·   Guardian %d / 3"%state.guard
		target = state.enemy
	var d := (target-p).rotated(yaw)
	var arrow:String = ["↑","↗","→","↘","↓","↙","←","↖"][posmod(roundi(atan2(d.x,-d.y)*4./PI),8)]
	return "%s     %s   %.0f m"%[title,arrow,d.length()]

func _resolve(p:Vector2) -> Vector2:
	p = p.clamp(Vector2(-92,-86),Vector2(92,86))
	for block in valley.obstacles:
		var center := Vector2(block.x,block.y)
		if p.distance_squared_to(center)<block.z*block.z:
			p = center+(p-center).normalized()*block.z
	return p

func step(move:Vector2,run:bool,dt:float) -> void:
	var p:Vector2 = state.pos
	var h := valley.surface(p,state.built)
	var swim := h<-.68 and absf(p.y)<63 and absf(p.x)<29
	var slope := (valley.surface(p+move*.4,state.built)-h)/.4
	var climb := slope>.56 and h>0.75 and not swim
	mode = "Swimming" if swim else ("Climbing" if run else "Hold Shift to climb") if climb else "Walking"
	if climb and not run: return
	var speed := 1.95 if climb else 2.5 if swim else 6.8 if run else 3.65
	var steps := maxi(1,ceili(speed*dt/.2))
	for j in steps:
		var q := _resolve(p+move*speed*dt/steps)
		# Cross the deck from an abutment. The rails bar sideways entry.
		if state.built and absf(q.x)<8.85:
			var side := signf(p.y-8.)
			if absf(p.y-8.)<=1.88:
				q.y = clampf(q.y,6.48,9.52)
			elif absf(q.y-8.)<=1.88:
				q.y = 8.+side*1.94
		p = q
	state.pos = p

func _encounter(dt:float) -> void:
	if state.guard<=0 or dt<=0: return
	var p:Vector2 = state.pos
	var enemy:Vector2 = state.enemy
	var chasing := p.distance_to(WATCH)<15.
	state.enemy = enemy.move_toward(p if chasing else WATCH,dt*2.1)
	cooldown = maxf(0.,cooldown-dt)
	if chasing and p.distance_to(enemy)<1.65 and cooldown<=0.:
		state.strength -= .25
		cooldown = 1.15
		if state.strength<=0.:
			state.pos = Valley.SPAWN
			state.strength = 1.
			state.enemy = WATCH
			valley.model.manifest()
			tell("You return to the pass. Your work remains.")

func update(scene,dt:float) -> void:
	var move := Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),
		int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W))).normalized().rotated(-yaw)
	var run := Input.is_key_pressed(KEY_SHIFT)
	var before:Vector2 = state.pos
	if dt>0.:
		step(move,run,dt)
		_encounter(dt)
	valley.grow(scene.world.society.regions[2].settlement_level)
	valley.sync(scene.world.elapsed,dt,state)
	var z:float = state.pos.y
	valley.current.position = Vector3(valley.river(z),0,z)
	valley.current.volume_db = -7.+4.*smoothstep(-35.,-56.,z)
	valley.current.stream_paused = scene.stopped
	valley.bell.stream_paused = scene.stopped
	var h := valley.surface(state.pos,state.built)
	var swimming := h<-.68 and absf(state.pos.y)<63 and absf(state.pos.x)<29
	var body := valley.model
	body.position = Vector3(state.pos.x,maxf(-1.,h) if swimming else h,state.pos.y)
	body.rotation = Vector3(.55 if swimming else .23 if mode=="Climbing" else 0.,yaw+PI,0.)
	var look := Vector3(-sin(yaw)*cos(pitch),sin(pitch),-cos(yaw)*cos(pitch))
	var target := body.position+Vector3.UP*1.43
	var distance := 0.
	if not first:
		for i in range(1,26):
			var probe := target-look*(.2*i)
			var p := Vector2(probe.x,probe.z)
			if probe.y<maxf(0. if absf(p.y)<63. else -4.,valley.surface(p,state.built))+.25 or not p.is_equal_approx(_resolve(p)): break
			distance = i*.2
	var inside := distance<1.1
	scene.cam.fov = 74 if inside else 62
	scene.cam.position = target+Vector3.UP*.16 if inside else target-look*distance
	scene.cam.position += valley.position
	scene.cam.look_at(scene.cam.position+look)
	body.animate(dt,not before.is_equal_approx(state.pos),run,inside)
	var sky := valley.sky
	panel.text = "M A N D A K I N I     /     %s   ·   %s   ·   %s   ·   %s"%["Eclipse" if sky.eclipse else sky.phase,sky.season,sky.weather,sky.moon_phase]
	panel.text += "\nStrength   %d%%      Lamps   %d / 3      %s"%[state.strength*100,state.lit.size(),"Paused" if scene.stopped else mode]
	panel.reset_size()
	guide.text = (notice if Time.get_ticks_msec()<until else _goal())+"\nWASD   Move     Shift   Run / Climb     E   Use     F   Pulse     V   View     C   Robes     M   Map     B   Island     H   Hide"
	guide.reset_size()

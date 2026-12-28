extends RefCounted
## Travel on the survey mesh. The separate island body rests throughout.
var shore := preload("res://visuals/landfall.gd").new()
var sail := preload("res://visuals/sailing.gd").new()
var service := preload("res://sim/pilgrimage.gd").new()
var active := false
var flying := true
var guided := false
var first := false
var yaw := 0.
var pitch := -.36
var state := {}
var chart := preload("res://visuals/chart.gd").new()
var wayside:Node3D
var top := Label.new()
var guide := Label.new()
var speech := Label.new()
var until := 0
var hidden := false
var mode := ""
var nearby := -1

func setup(scene) -> void:
	scene.panel(top,Vector2(28,26),18)
	scene.panel(guide,Vector2(28,-94),16)
	guide.anchor_top = 1
	guide.anchor_bottom = 1
	scene.panel(speech,Vector2(28,-275),18)
	speech.anchor_top = 1
	speech.anchor_bottom = 1
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech.size = Vector2(760,0)
	scene.hud.add_child(chart)
	for widget in [chart,top,guide,speech]: widget.hide()

func bind(scene,resume:bool) -> void:
	var j:Dictionary = scene.world.avatar.journey
	j.merge({"travel":{}})
	state = j.travel
	state.merge({"zone":"home","point":Vector2.ZERO,"height":475.,"yaw":0.,"pick":1,"visited":[0],"stories":{}})
	if resume:
		match state.zone:
			"valley": valley(scene)
			"foot","air","boat": enter(scene,true)

func valley(scene) -> void:
	if active: leave(scene)
	if not scene.passage.active: scene.passage.enter(scene)
	state.zone = "valley"
	if 5 not in state.visited: state.visited.append(5)

func enter(scene,resuming:=false) -> void:
	var from_valley:bool = scene.passage.active
	if from_valley: scene.passage.leave(scene)
	if not scene.terrain.visible: scene.toggle_world()
	var t = scene.terrain
	active = true
	guided = false
	hidden = false
	until = 0
	scene.island.process_mode = Node.PROCESS_MODE_DISABLED
	scene.pilgrim.display.hide()
	scene.cam.environment = t.travel_env
	t.set_travel(true)
	if wayside==null:
		wayside = preload("res://visuals/wayside.gd").new()
		t.add_child(wayside)
		wayside.setup(t,scene)
		chart.setup(t)
	wayside.show()
	wayside.process_mode = Node.PROCESS_MODE_INHERIT
	wayside.model.dress(scene.world.avatar.journey.get("palette",0))
	if not resuming:
		state.point = t.valley_site+scene.passage.state.pos if from_valley else scene.world.avatar.pos
		state.height = maxf(0,t.floor_at(state.point))+475.
		state.yaw = 0.
	yaw = state.yaw
	if resuming and state.zone=="boat":
		sail.launch(scene,true)
		if not sail.active: _air(scene)
	elif resuming and state.zone=="foot":
		_land(scene,false)
	else:
		_air(scene)
	update(scene,0.)

func leave(scene) -> void:
	sail.stop()
	shore.clear(scene)
	active = false
	guided = false
	state.zone = "home"
	for widget in [chart,top,guide,speech]: widget.hide()
	wayside.bell.stop()
	wayside.hide()
	wayside.process_mode = Node.PROCESS_MODE_DISABLED
	scene.terrain.set_travel(false)
	scene.island.process_mode = Node.PROCESS_MODE_INHERIT
	scene.toggle_world()
	scene.cam.far = 8800.
	scene.pilgrim.display.show()
	scene.pilgrim.update(scene,0.)

func _air(scene) -> void:
	sail.stop()
	flying = true
	state.zone = "air"
	pitch = -.48
	wayside.groves.hide()
	wayside.model.hide()
	scene.cam.near = 1.2
	scene.cam.far = 31000.
	scene.cam.fov = 72.

func _land(scene,portal:=true) -> void:
	var auto := guided
	guided = false
	sail.stop()
	if portal and auto and state.pick==0:
		leave(scene)
		return
	if portal and auto and state.pick==5:
		valley(scene)
		return
	if portal and shore.inside(scene,true): return
	flying = false
	state.zone = "foot"
	first = false
	pitch = -.09
	wayside.groves.show()
	wayside.groves.refresh(state.point)
	state.point = wayside.resolve(state.point)
	if portal: wayside.model.manifest()
	scene.cam.near = .05
	scene.cam.far = 8800.

func tell(line:String,seconds:=4.) -> void:
	speech.text = line
	speech.size = Vector2(760,0)
	until = Time.get_ticks_msec()+roundi(seconds*1000)

func _name(scene,i:int) -> String:
	if i==0: return "Home island"
	if i==5: return "Mandakini"
	return scene.world.society.regions[i-1].name

func _story(scene) -> void:
	if nearby<=0 or nearby>=5 or state.point.distance_to(scene.terrain.sites[nearby])>6.5:
		tell("Stand on a station’s round platform to hear its creation story.")
		return
	if not state.stories.has(nearby):
		var region:Dictionary = scene.world.society.regions[nearby-1]
		for a in scene.world.agents:
			if a.region==nearby-1:
				var source := "%s   ·   %s   ·   %s   ·   Life %d"%[region.name,region.language,a.name,a.life]
				state.stories[nearby] = source+"\n"+scene.world.tradition.story(a)
				wayside.bell.pitch_scale = .92+state.stories.size()*.12
				wayside.bell.play()
				break
	if state.stories.has(nearby): tell(state.stories[nearby],11.)
	else: tell("No one currently lives in this region. Return after the next migration.")

func handle(scene,e:InputEvent) -> void:
	if e is InputEventMouseMotion and not chart.visible and not guided:
		if sail.active:
			sail.orbit = wrapf(sail.orbit-e.relative.x*.003,-PI,PI)
			sail.elevation = clampf(sail.elevation+e.relative.y*.003,.08,1.28)
			return
		yaw = wrapf(yaw-e.relative.x*.0028,-PI,PI)
		pitch = clampf(pitch-e.relative.y*.0028,-1.45,1.35)
		return
	if not e is InputEventKey or not e.pressed or e.echo: return
	match e.keycode:
		KEY_M:
			chart.journal = false
			chart.visible = not chart.visible
			guided = false
		KEY_J:
			if chart.visible: chart.journal = not chart.journal
		KEY_ESCAPE:
			chart.hide()
			guided = false
		KEY_G:
			if flying:
				leave(scene)
				return
			state.height = maxf(0.,scene.terrain.floor_at(state.point))+260.
			_air(scene)
			chart.hide()
		KEY_H: hidden = not hidden
		KEY_TAB,KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6:
			guided = false
			state.pick = (state.pick+1)%6 if e.keycode==KEY_TAB else e.keycode-KEY_1
		KEY_X:
			chart.hide()
			if guided: guided = false
			elif not scene.stopped:
				if not flying:
					state.height = maxf(0.,scene.terrain.floor_at(state.point))+260.
					_air(scene)
				guided = true
		KEY_ENTER,KEY_KP_ENTER:
			if flying and not chart.visible and not scene.stopped: _land(scene)
		KEY_Z:
			if not scene.stopped and not chart.visible and not guided:
				if sail.active: _land(scene,false)
				else: sail.launch(scene)
		KEY_E:
			if not flying and not chart.visible and not scene.stopped and not sail.active:
				if nearby>0 and state.point.distance_to(scene.terrain.sites[nearby])<=6.5:
					tell(service.contract(scene.world,nearby))
				else: tell("Walk to a waystation’s lamp for a delivery.")
		KEY_V:
			if not flying and not sail.active: first = not first
		KEY_T:
			if not flying and not chart.visible and not scene.stopped: _story(scene)
	if active: update(scene,0.)

func _flight(scene,dt:float) -> void:
	var t = scene.terrain
	var p:Vector2 = state.point
	var limit:Vector2 = Vector2.ONE*(t.HALF-1.)
	if guided:
		var target:Vector2 = t.sites[state.pick]+Vector2(0,10)
		if state.pick==5: target = t.valley_site+scene.world.avatar.journey.get("pos",Vector2(-11,40))
		var delta := target-p
		if dt>0. and delta.length()<2.:
			state.point = target
			yaw = 0.
			_land(scene)
			return
		yaw = atan2(-delta.x,-delta.y)
		pitch = lerpf(-1.19,-.38,smoothstep(0.,750.,delta.length()))
		var speed := clampf(delta.length()*1.65,42.,840.)
		p = p.move_toward(target,speed*dt)
		var floor_y := maxf(0.,t.floor_at(p))
		if t.on_plateau(p): floor_y = maxf(floor_y,t.VALLEY_BASE+24.)
		var clearance := lerpf(12.,450.,smoothstep(0.,850.,delta.length()))
		state.height = maxf(floor_y+minf(80.,clearance),move_toward(state.height,floor_y+clearance,dt*2000.))
	else:
		var rise := int(Input.is_key_pressed(KEY_E))-int(Input.is_key_pressed(KEY_Q))
		var v := _movement()
		var speed := 1050. if Input.is_key_pressed(KEY_SHIFT) else 300.
		var motion := Vector3(v.x,rise,v.y).normalized()*speed*dt
		p = (p+Vector2(motion.x,motion.z)).clamp(-limit,limit)
		state.height = clampf(state.height+motion.y,maxf(0.,t.floor_at(p))+55.,4800.)
	state.point = p
	scene.cam.position = Vector3(p.x,state.height,p.y)
	scene.cam.look_at(scene.cam.position+_look()*100.)
	mode = "Guided flight" if guided else "Flight"

func _movement() -> Vector2:
	var x := int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A))
	var z := int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W))
	return Vector2(x,z).normalized().rotated(-yaw)

func _look() -> Vector3:
	return Vector3(-sin(yaw)*cos(pitch),sin(pitch),-cos(yaw)*cos(pitch))

func step(t,move:Vector2,run:bool,dt:float) -> void:
	var p:Vector2 = state.point
	var h := shore.surface(t,p)
	var slope := (shore.surface(t,p+move*.5)-h)*2.
	var swim := h<-.69
	var steep := slope>.66 and not swim
	mode = "Swimming" if swim else ("Climbing" if run else "Hold Shift to climb") if steep else "On foot"
	if steep and not run: return
	var speed := (4. if swim else (8.2 if run else 3.85)/sqrt(1.+slope*slope))
	var n := maxi(1,ceili(speed*dt/.21))
	for i in n:
		p = wayside.resolve(p+move*dt*speed/n)
	state.point = p
	wayside.groves.refresh(p)

func _walk(scene,dt:float) -> void:
	var t = scene.terrain
	var p:Vector2 = state.point
	var run := Input.is_key_pressed(KEY_SHIFT)
	step(t,_movement() if dt>0. else Vector2.ZERO,run,dt)
	if shore.inside(scene): return
	var body = wayside.model
	var h := shore.surface(t,state.point)
	body.position = Vector3(state.point.x,maxf(-1.,h),state.point.y)
	body.rotation = Vector3(.51 if h<-.69 else (.23 if mode=="Climbing" else 0.),yaw+PI,0.)
	var eye:Vector3 = body.position+Vector3.UP*1.46
	var look := _look()
	var distance := 0.
	if not first:
		for i in range(1,26):
			var probe := eye-look*(.2*i)
			var q := Vector2(probe.x,probe.z)
			if probe.y<maxf(0.,t.floor_at(q))+.23 or not q.is_equal_approx(wayside.resolve(q)): break
			distance = i*.2
	var inside := distance<1.1
	scene.cam.fov = 76 if inside else 62
	scene.cam.position = eye+Vector3.UP*.14 if inside else eye-look*distance
	scene.cam.look_at(scene.cam.position+look)
	body.animate(dt,not p.is_equal_approx(state.point),run,inside)

func update(scene,dt:float) -> void:
	var t = scene.terrain
	if chart.visible: dt = 0.
	if flying: _flight(scene,dt)
	if not active: return
	if sail.active: sail.update(scene,dt)
	elif not flying: _walk(scene,dt)
	if not active: return
	shore.approach(scene,dt)
	state.yaw = yaw
	t.sync_travel(scene.world.elapsed,not flying)
	wayside.sync(scene.world.elapsed,dt,state.stories)
	nearby = -1
	if not flying:
		for i in range(1,5):
			if state.point.distance_to(t.sites[i])<20.:
				nearby = i
				if i not in state.visited: state.visited.append(i)
	var visible := not hidden and not chart.visible
	top.visible = visible
	guide.visible = visible
	speech.visible = visible and Time.get_ticks_msec()<until
	if chart.visible:
		chart.stories = state.stories
		chart.sailing = sail.active
		chart.travel = state
		chart.update_chart(scene.world,state.point,yaw,state.pick,state.visited,flying)
	if not visible: return
	var delta:Vector2 = (t.sites[state.pick]-state.point).rotated(yaw)
	var arrow:String = ["↑","↗","→","↘","↓","↙","←","↖"][posmod(roundi(atan2(delta.x,-delta.y)*4./PI),8)]
	var location:String = _name(scene,nearby) if nearby>0 else "Bhūloka"
	var height:float = state.height if flying else maxf(0.,t.floor_at(state.point))
	top.text = "%s     /     %s   ·   %s\n%.0f m elevation     ·     Stories  %d / 4"%[location,"Paused" if scene.stopped else mode,t.sky.phase,height,state.stories.size()]
	top.text += "\nDeliveries  %d     ·     Retellings  %d"%[state.get("deliveries",0),state.get("retellings",0)]
	top.reset_size()
	var target := "%s   %s   %d m"%[_name(scene,state.pick),arrow,roundi(delta.length())]
	if guided: target += "     ·     X   Cancel flight"
	elif nearby>0:
		target = "T   Hear the local creation story" if state.point.distance_to(t.sites[nearby])<6.5 else "Walk to the lamp to hear the local creation story"
	var job := service.hint(scene.world,nearby)
	if job and nearby>0 and state.point.distance_to(t.sites[nearby])<=6.5:
		target += "      E   "+job
	elif not state.get("parcel",{}).is_empty(): target += "      ·      "+job
	if not sail.active and sail.open_water(t,state.point): target += "      Z   Launch boat"
	var keys := "E / Q   Rise / Lower     Enter   Land     G   Home" if flying else "Shift   Run / Climb     V   View     G   Fly"
	if sail.active:
		guide.text = target+"\n"+sail.controls()+"     M   Map     Tab   Select"
	else:
		guide.text = target+"\nWASD   Move     "+keys+"     M   Map     Tab   Select     X   Fly to destination"
	guide.reset_size()

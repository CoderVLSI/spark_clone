extends Node3D

var world := preload("res://sim/world.gd").new()
var island := preload("res://visuals/island.gd").new()
var gemini := preload("res://ai/gemini.gd").new()
var cam := Camera3D.new()
var hud := CanvasLayer.new()
var top := Label.new()
var info := Label.new()
var controls := Label.new()
var focus := Vector3(0,8,-5)
var yaw := 0.0
var pitch := .08
var distance := 50.0
var selected := -1
var speed := 1
var stopped := false
var until_request := 5.0
var capture := false
var opening := preload("res://cinema/opening.gd").new()
var atlas := preload("res://visuals/atlas.gd").new()
const Archive = preload("res://sim/archive.gd")
var terrain := preload("res://visuals/bhuloka.gd").new()
var persistent := false
var save_due := 60.
var feedback := ""
var message_until := 0
var history_index := -1
var details := Label.new()
var logbook := false
const Measure = preload("res://sim/measure.gd")
var kin := preload("res://visuals/kinship.gd").new()
var maya := preload("res://visuals/maya.gd").new()
var lab := preload("res://visuals/lab.gd").new()
var home_world = null
var home_history := []
var history := []
var pending_seed := 108
var pending_arm := 1
var speed_at_home := 1
var stopped_at_home := false
var pilgrim := preload("res://visuals/pilgrim.gd").new()
var passage := preload("res://visuals/passage.gd").new()
var expedition := preload("res://visuals/expedition.gd").new()
var observer_speed := 1
var first_manifestation := false
var marker := MeshInstance3D.new()
var dialogue := preload("res://visuals/conversation.gd").new()
var inquiry := preload("res://visuals/inquiry.gd").new()
var source := preload("res://visuals/source.gd").new()
var warnings := preload("res://visuals/warnings.gd").new()


func _ready() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	world.setup(108)
	add_child(terrain)
	persistent = not capture and DisplayServer.get_name() != "headless" and not OS.get_cmdline_args().has("-s") and not OS.get_cmdline_args().has("--script")
	if persistent and Archive.restore(world):
		notify("Resumed saved world")
		save_due = world.elapsed+60.

	world.disasters.enabled = true
	world.minds.enabled = true
	world.geology.enabled = true
	world.civilization.enabled = true
	world.gifts.enabled = true
	add_child(island)
	island.assemble(world)
	island.sync(world,1.)
	add_child(gemini)
	gemini.decisions.connect(_receive_decisions)
	world.sampled.connect(_sample)
	add_child(cam)
	var ring := TorusMesh.new()
	ring.inner_radius = .61
	ring.outer_radius = .68
	marker.mesh = ring
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("ffeb91")
	marker.material_override = glow
	marker.visible = false
	add_child(marker)
	cam.far = 1600
	cam.fov = 45
	add_child(hud)
	panel(top,Vector2(26,25),20)
	panel(info,Vector2(26,92),17)
	panel(details,Vector2(26,92),16)
	details.anchor_left = 1
	details.anchor_right = 1
	details.position.x = get_viewport().get_visible_rect().size.x-458
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.size = Vector2(432,0)
	details.visible = false
	panel(controls,Vector2(26,-65),15)
	controls.anchor_top = 1
	controls.anchor_bottom = 1
	controls.text = "P Avatar   Tab Follow   Enter Chat   O Source   U Inquiry   7 Quake   8 Lightning   9 Volcano   Y Māyāsura   L Lab   K Kinship   M Map   G World   Space Pause   F Speed   F5 Save"
	hud.add_child(atlas)
	atlas.world = world
	atlas.visible = false
	atlas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	atlas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(lab)
	lab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lab.visible = false
	hud.add_child(kin)
	kin.visible = false
	kin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	kin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lab.world = world
	lab.samples = history
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	update_camera()
	add_child(opening)
	opening.finished.connect(end_opening)
	pilgrim.setup(self)
	passage.setup(self)
	expedition.setup(self)
	hud.add_child(maya)
	maya.visible = false
	maya.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	maya.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for menu in [source,inquiry]:
		hud.add_child(menu)
		menu.hide()
		menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(warnings)
	warnings.setup(self)
	add_child(dialogue)
	dialogue.setup(gemini)
	if persistent and world.avatar.active:
		manifest(true)
	elif persistent and world.elapsed == 0:
		first_manifestation = true
		start_opening()
	if capture:
		screenshots()

func panel(label: Label, pos: Vector2, size_pt: int) -> void:
	hud.add_child(label)
	label.position = pos
	label.add_theme_font_size_override("font_size",size_pt)
	label.add_theme_color_override("font_color",Color("fff1ce"))
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("091b2ad9")
	bg.set_corner_radius_all(7)
	bg.content_margin_left = 17
	bg.content_margin_right = 17
	bg.content_margin_top = 10
	bg.content_margin_bottom = 10
	label.add_theme_stylebox_override("normal",bg)

func update_camera() -> void:
	marker.visible = selected >= 0 and hud.visible
	if selected >= 0:
		marker.position = island.people[selected].position + Vector3.UP*.09
		focus = island.people[selected].position+Vector3.UP
	cam.position = focus+Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*distance
	cam.look_at(focus)

func _process(delta: float) -> void:
	if dialogue.visible or maya.visible or kin.visible or opening.running or inquiry.visible or source.visible:
		warnings.banner.hide()
		warnings.audio.stream_paused = true
	if dialogue.visible or source.visible: return
	if inquiry.visible:
		inquiry.advance(delta)
		return
	if maya.visible:
		maya.advance(delta)
		return
	if kin.visible: return
	var dt := minf(delta,.15)
	if opening.running:
		opening.advance(delta)
		if opening.running:
			var approach := smoothstep(3.95,5.95,opening.phase)
			yaw = lerpf(-.64,0,approach)
			distance = lerpf(158,50,approach)
			pitch = lerpf(.88,.08,approach)
			update_camera()
		return
	if not stopped:
		world.advance(dt*speed)
		if persistent and home_world == null and world.elapsed >= save_due:
			save_now()
		until_request -= dt
		if until_request <= 0 and not capture and home_world == null and not lab.visible:
			gemini.consider(world.observations())
			until_request = 5
		if not terrain.visible and not lab.visible and not passage.active:
			island.sync(world,dt*speed)
	warnings.sync(self)
	if world.avatar.active:
		if expedition.active: expedition.update(self,0. if stopped else dt)
		else:
			terrain.water.set_shader_parameter("clock",world.elapsed)
			if passage.active: passage.update(self,0. if stopped else dt)
			else: pilgrim.update(self,0. if stopped else dt)
			if not stopped: expedition.shore.outside(self)
		return
	if lab.visible:
		lab.queue_redraw()
		return
	var move := Vector3(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),0,
		float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
	if terrain.visible:
		terrain.survey(cam,Vector2(move.x,move.z),dt,world)
		top.text = "B H U L O K A      /      16 × 16 km      ·      X %.2f km     Z %.2f km     /     G   Home" % [terrain.target.x*.001,terrain.target.y*.001]
		info.visible = true
		info.text = "Gold   Home island     ·     Coloured markers   Regional expeditions"
		info.autowrap_mode = TextServer.AUTOWRAP_OFF
		info.reset_size()
		return
	if move.length() > 0 and not atlas.visible:
		selected = -1
		logbook = false
		focus += move.normalized().rotated(Vector3.UP,yaw)*delta*distance*.55
		focus = focus.limit_length(108)
	update_camera()
	var state := "Paused" if stopped else "%d×" % speed
	top.text = "A V Y A K T A      /      %d lives      ·      %d %s      ·      %02d:%02d      %s      /      %s" % [world.agents.size(),world.rebirths,"rebirth" if world.rebirths == 1 else "rebirths",int(world.elapsed/60),int(world.elapsed)%60,state,gemini.status if home_world == null else "Trial %d   ·   Seed %d"%[lab._arm(),world.research_seed]]
	top.text += "   /   "+world.tradition.yuga
	if Time.get_ticks_msec() < message_until:
		top.text += "   ·   "+feedback
	if atlas.visible:
		atlas.queue_redraw()
	details.visible = selected >= 0 and not atlas.visible and logbook
	info.visible = not atlas.visible and (selected >= 0 or world.flooding or world.rebirths > 0 or not world.fires.is_empty())
	if selected >= 0:
		var a: Dictionary = world.agents[selected]
		if details.visible:
			history_index = clampi(history_index,-1,a.life-2)
			var page := "Current life" if history_index < 0 else "Earlier life %d / %d" % [history_index+1,a.life-1]
			var detail: String = world.lineage.describe(a) if history_index < 0 else world.lineage.previous(a,history_index)
			if history_index < 0:
				detail += "\n\n"+world.forecast.describe(a)+"\n"+world.forecast.summary()
				detail += "\n\nMemories\n"+"\n".join(a.highlights.slice(0,5))
			details.text = "%s    ·    [  ] Browse\n\n%s" % [page,detail]
			details.size = Vector2(432,0)
		info.text = "%s    /    Life %d    ·    %s\nHealth %d%%    Hunger %d%%    Karma %d" % [a.name,a.life,a.action.capitalize(),a.hp*100,a.hunger*100,a.karma]
		info.text += "\n%s   ·   %s   ·   %s" % [world.tradition.stage(a),world.society.regions[a.region].name,a.language]
		info.text += "\n%s   /   %s" % [a.culture,a.country if a.country else "No country"]
		info.text += "\n\nCreation story   ·   %s Yuga\n%s\n" % [world.tradition.yuga,world.tradition.story(a)]
		if not a.memory.is_empty():
			info.text += "\n"+str(a.memory.front())
		if not a.thought.is_empty():
			info.text += "\nGemini   "+a.thought
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.size = Vector2(380,0)
	else:
		info.text = "Flood surge   /   Avoid red pools" if world.flooding else world.events.front()
		if not world.fires.is_empty():
			info.text = "Wildfire   /   %d burning trees" % world.fires.size()
	if info.visible:
		info.reset_size()
		if selected >= 0 or info.autowrap_mode != TextServer.AUTOWRAP_OFF:
			info.size.x = 380
	top.reset_size()

func view(index: int) -> void:
	logbook = false
	selected = -1
	focus = [Vector3(0,8,-5),Vector3.ZERO,Vector3(0,6,-8)][index]
	distance = [50.,143.,32.][index]
	pitch = [.08,1.13,.055][index]
	yaw = [0.,.4,-.42][index]
	update_camera()

func follow(index: int) -> void:
	selected = index
	history_index = -1
	logbook = true
	distance = 8
	pitch = .36
	update_camera()

func start_opening() -> void:
	atlas.visible = false
	view(0)
	hud.visible = false
	opening.begin()

func end_opening() -> void:
	view(0)
	hud.visible = true

	if first_manifestation:
		first_manifestation = false
		manifest()

func manifest(resume:=false) -> void:
	if home_world != null:
		notify("Return home with L then B to manifest.")
		return
	observer_speed = speed
	speed = 1
	selected = -1
	atlas.visible = false
	hud.visible = true
	for item in [controls,top,details,info,marker]:
		item.visible = false
	world.avatar.active = true
	if terrain.visible: toggle_world()
	expedition.shore.begin(self)
	pilgrim.enter(self)
	expedition.bind(self,resume)

func withdraw() -> void:
	if expedition.active: expedition.leave(self)
	expedition.state.zone = "home"
	if passage.active: passage.leave(self)
	pilgrim.leave(self)
	expedition.shore.end(self)
	world.avatar.active = false
	speed = observer_speed
	controls.visible = true
	top.visible = true
	view(0)

func _unhandled_input(e: InputEvent) -> void:
	if source.visible:
		source.handle(self,e)
		return
	if inquiry.visible:
		inquiry.handle(self,e)
		return
	if dialogue.visible:
		if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE: dialogue.close()
		return
	if maya.visible:
		maya.handle(self,e)
		if expedition.active and not maya.visible:
			expedition.wayside.process_mode = Node.PROCESS_MODE_INHERIT
		if passage.active and not maya.visible:
			passage.valley.process_mode = Node.PROCESS_MODE_INHERIT
			passage.update(self,0.)
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_Y and not opening.running and not kin.visible:
		if passage.active:
			passage.valley.process_mode = Node.PROCESS_MODE_DISABLED
		if expedition.active: expedition.wayside.process_mode = Node.PROCESS_MODE_DISABLED
		maya.open(self)
		return
	if opening.running:
		if e is InputEventKey and e.pressed and e.keycode in [KEY_SPACE,KEY_ESCAPE]:
			opening.stop()
		return
	if e is InputEventKey and e.pressed and not e.echo and home_world==null and not (kin.visible or lab.visible or atlas.visible or terrain.visible or expedition.active or passage.active):
		if e.keycode==KEY_U:
			inquiry.open(self)
			return
		if e.keycode==KEY_O:
			source.open(self)
			return
		if e.keycode in [KEY_ENTER,KEY_KP_ENTER]:
			var a := {}
			if world.avatar.active:
				a = world.avatar.nearby(world)
				if a.is_empty():
					pilgrim.display.show()
					pilgrim.display.tell("Move within 4 m of a resident to talk.")
					return
			else:
				if selected<0: follow(0)
				a = world.agents[selected]
			dialogue.open(self,a)
			return
		if e.keycode in [KEY_7,KEY_8,KEY_9]:
			hud.show()
			warnings.trigger(self,e.keycode-KEY_7)
			return
	if world.avatar.active:
		if e is InputEventKey and e.pressed and not e.echo:
			match e.keycode:
				KEY_B:
					if passage.active:
						passage.leave(self)
						expedition.state.zone = "home"
					else: expedition.valley(self)
					return
				KEY_Z:
					if not stopped and not expedition.active and not passage.active:
						expedition.enter(self)
						expedition.state.point = Vector2(0,74)
						expedition.yaw = PI
						expedition.sail.launch(self)
						expedition.update(self,0.)
						return
				KEY_R:
					if not stopped and not expedition.active and not passage.active:
						pilgrim.display.tell(expedition.service.share(world),5.)
						return
				KEY_G,KEY_M:
					if not expedition.active:
						expedition.enter(self)
						if e.keycode==KEY_G: return
					expedition.handle(self,e)
					return
				KEY_C:
					var index:int = (world.avatar.journey.get("palette",0)+1)%pilgrim.model.ROBES.size()
					world.avatar.journey.palette = index
					pilgrim.model.dress(index)
					if passage.active: passage.valley.model.dress(index)
					if expedition.active: expedition.wayside.model.dress(index)
					return
				KEY_P,KEY_ESCAPE:
					if e.keycode==KEY_ESCAPE and expedition.active and (expedition.chart.visible or expedition.guided):
						expedition.handle(self,e)
						return
					withdraw()
					return
				KEY_L:
					withdraw()
					show_lab(true)
					return
				KEY_SPACE:
					stopped = not stopped
					return
				KEY_F5:
					save_now()
					if expedition.active: expedition.tell(feedback)
					elif passage.active: passage.tell(feedback)
					else: pilgrim.display.tell(feedback)
					return
		if expedition.active: expedition.handle(self,e)
		elif passage.active: passage.handle(self,e)
		else: pilgrim.handle(self,e)
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_P and not lab.visible and not kin.visible:
		manifest()
		return
	if kin.visible:
		if e is InputEventKey and e.pressed and e.keycode in [KEY_ESCAPE,KEY_K]:
			kin.visible = false
			island.process_mode = Node.PROCESS_MODE_INHERIT
		else:
			kin.navigate(e)
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_K and not lab.visible:
		if terrain.visible: toggle_world()
		atlas.visible = false
		hud.visible = true
		kin.world = world
		kin.trail.clear()
		var resident: Dictionary = world.agents[maxi(0,selected)]
		kin.open_record(world.lineage._key(resident),false)
		kin.visible = true
		island.process_mode = Node.PROCESS_MODE_DISABLED
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_L or (e.keycode == KEY_ESCAPE and lab.visible):
			show_lab(not lab.visible)
			return
		if lab.visible:
			lab_input(e.keycode)
			return
		if e.keycode == KEY_F5:
			save_now()
			return
		if e.keycode == KEY_G:
			toggle_world()
			return
	if lab.visible:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var canvas := lab.size
			var k := minf(canvas.x/1440.,canvas.y/810.)
			var pos: Vector2 = (e.position-(canvas-lab.PAGE*k)*.5)/k
			for arm in 4:
				if Rect2(947+(arm%2)*215,410+floori(arm/2.)*50,206,42).has_point(pos):
					lab_input(KEY_1+arm)
		return
	if terrain.visible:
		if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			terrain.azimuth -= e.relative.x*.005
			terrain.elevation = clampf(terrain.elevation+e.relative.y*.005,.28,1.54)
		if e is InputEventMouseButton and e.pressed:
			if e.button_index == MOUSE_BUTTON_WHEEL_UP: terrain.range_m = maxf(450,terrain.range_m*.8)
			if e.button_index == MOUSE_BUTTON_WHEEL_DOWN: terrain.range_m = minf(21200,terrain.range_m*1.25)
		if not (e is InputEventKey and e.keycode in [KEY_F,KEY_SPACE,KEY_H]):
			return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_M:
		hud.visible = true
		atlas.visible = not atlas.visible
		return
	if atlas.visible and not (e is InputEventKey and e.keycode in [KEY_SPACE,KEY_F,KEY_R]):
		return
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		yaw -= e.relative.x*.005
		pitch = clampf(pitch+e.relative.y*.004,.018,1.52)
	if e is InputEventMouseButton and e.pressed:
		match e.button_index:
			MOUSE_BUTTON_WHEEL_UP: distance = maxf(3,distance*.88)
			MOUSE_BUTTON_WHEEL_DOWN: distance = minf(240,distance/.88)
			MOUSE_BUTTON_LEFT:
				var best := 24.0
				var id := -1
				for a in world.agents:
					var p: Vector3 = island.people[a.id].position+Vector3.UP
					if not cam.is_position_behind(p):
						var gap := cam.unproject_position(p).distance_to(e.position)
						if gap < best:
							id = a.id
							best = gap
				if id >= 0:
					follow(id)
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_1,KEY_2,KEY_3: view(e.keycode-KEY_1)
			KEY_SPACE: stopped = not stopped
			KEY_F: speed = 1 if speed == 16 else speed*4
			KEY_TAB: follow((selected+1)%world.agents.size())
			KEY_R: start_opening()
			KEY_I:
				if selected < 0: follow(0)
				else: logbook = not logbook
			KEY_BRACKETLEFT,KEY_BRACKETRIGHT:
				if selected >= 0:
					logbook = true
					history_index += 1 if e.keycode == KEY_BRACKETLEFT else -1
			KEY_H: hud.visible = not hud.visible

func screenshots() -> void:
	hud.visible = false
	for i in 4:
		if i == 3:
			follow(0)
			hud.visible = true
		else:
			view(i)
		for tick in 2:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://view%d.png"%i)
	get_tree().quit()

func notify(message: String) -> void:
	feedback = message
	message_until = Time.get_ticks_msec()+3500

func save_now() -> void:
	if home_world != null:
		notify("Experiments are temporary. Press L then E to export.")
		return
	save_due = world.elapsed+60
	if persistent:
		notify("Saved" if Archive.save(world) else "Save failed")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and persistent:
		save_now()

func toggle_world() -> void:
	if not terrain.formed:
		terrain.build()
	terrain.visible = not terrain.visible
	island.visible = not terrain.visible
	details.visible = false
	hud.visible = true
	atlas.visible = false
	marker.visible = false
	cam.environment = terrain.environment if terrain.visible else null
	cam.far = 45000 if terrain.visible else 1600
	cam.near = 5 if terrain.visible else .05
	if not terrain.visible:
		island.sync(world,1.)
		view(1)

func _receive_decisions(items: Array) -> void:
	if home_world == null and not (maya.visible or inquiry.visible or source.visible or dialogue.visible):
		world.apply_decisions(items)

func _sample() -> void:
	history.append(Measure.sample(world))
	if history.size() > 3600:
		history.pop_front()

func show_lab(on: bool) -> void:
	hud.visible = true
	atlas.visible = false
	lab.visible = on
	if on:
		if terrain.visible:
			toggle_world()
		lab.inspecting = false
		pending_seed = world.research_seed
		pending_arm = lab._arm()
		lab.message = "Home world   ·   Enter for scripted trials, C for cognition or Y for the Māyāsura experiment." if home_world == null else "Trial   ·   E exports the last 3,600 seconds. B restores home."
		lab.queue_redraw()
	else:
		island.sync(world,1.)

func lab_input(code: int) -> void:
	if lab.inspecting and code not in [KEY_J,KEY_LEFT,KEY_RIGHT,KEY_TAB,KEY_SPACE,KEY_F,KEY_B]:
		return
	match code:
		KEY_J:
			if world.trial.policy=="scripted":
				lab.message = "Press C to begin a new offline cognition trial with 100 adaptive residents."
			else:
				lab.inspecting = not lab.inspecting
		KEY_TAB, KEY_RIGHT, KEY_LEFT:
			lab.resident = posmod(lab.resident+(-1 if code==KEY_LEFT else 1),world.agents.size())
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_N:
			if code == KEY_N:
				pending_seed += 1
			else:
				pending_arm = code - KEY_1 + 1
			lab.message = "Ready   ·   Seed %d   /   %s   ·   Enter starts a fresh trial and replaces any current trial." % [pending_seed,lab.ARMS[pending_arm-1]]
		KEY_ENTER, KEY_KP_ENTER, KEY_C:
			if home_world == null:
				if persistent and not Archive.save(world):
					lab.message = "Save failed. Home world unchanged."
					return
				home_world = world
				home_history = history
				speed_at_home = speed
				stopped_at_home = stopped
			var fresh := preload("res://sim/world.gd").new()
			fresh.recall_sites = code!=KEY_C and pending_arm in [2,4]
			fresh.allow_sharing = code==KEY_C or pending_arm in [1,2]
			fresh.setup(pending_seed)
			lab.inspecting = code==KEY_C
			if lab.inspecting:
				fresh.configure("adaptive",0,true)
			fresh.sampled.connect(_sample)
			swap_world(fresh,[])
			stopped = false
			speed = 1 if lab.inspecting else 4
			lab.message = "Offline trial   ·   4× speed   ·   L to observe the island, E to export, B to return home."
			if lab.inspecting:
				lab.message = "Adaptive trial   ·   J shows simulated internal states. B returns home."
		KEY_B:
			if home_world != null:
				swap_world(home_world,home_history)
				home_world = null
				home_history = []
				speed = speed_at_home
				stopped = stopped_at_home
				show_lab(true)
				lab.message = "Home restored. Trials never change the home save."
		KEY_SPACE, KEY_F:
			if code == KEY_F: speed = 1 if speed == 16 else speed*4
			else: stopped = not stopped
			lab.message = ("Home" if home_world == null else "Trial")+"   ·   "+("Paused" if stopped else "%d× speed"%speed)
		KEY_E:
			var path := export_history()
			lab.message = "Saved   ·   "+path if path else "No data yet, or the export folder was unavailable."
	lab.queue_redraw()

func swap_world(next, rows:Array) -> void:
	kin.world = null
	world = next
	history = rows
	atlas.world = world
	lab.world = world
	lab.samples = history
	history_index = -1
	remove_child(island)
	island.queue_free()
	island = preload("res://visuals/island.gd").new()
	add_child(island)
	island.assemble(world)
	island.sync(world,1.)
	view(1)

func export_history() -> String:
	if history.is_empty(): return ""
	var dir := "user://research"
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir)) != OK:
		return ""
	var path := dir+"/%s-%d-%d-%d-%d.csv" % ["home" if home_world == null else world.trial.policy,world.research_seed,lab._arm(),int(Time.get_unix_time_from_system()),Time.get_ticks_usec()]
	var file := FileAccess.open(path,FileAccess.WRITE)
	if not file: return ""
	file.store_csv_line(["seed","recall","sharing"]+Measure.COLUMNS)
	var prefix := PackedStringArray([str(world.research_seed),str(int(world.recall_sites)),str(int(world.allow_sharing))])
	for item in history:
		if not file.store_csv_line(prefix+Measure.row(item,Measure.COLUMNS)):
			return ""
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	return path if ok else ""

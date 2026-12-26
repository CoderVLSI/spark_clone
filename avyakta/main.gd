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
var marker := MeshInstance3D.new()


func _ready() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	world.setup(108)
	add_child(island)
	island.assemble(world)
	add_child(gemini)
	gemini.decisions.connect(world.apply_decisions)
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
	panel(controls,Vector2(26,-65),16)
	controls.anchor_top = 1
	controls.anchor_bottom = 1
	controls.text = "Right drag  Orbit      Wheel  Zoom      WASD  Pan      Click / Tab  Follow      1–3  Views      Space  Pause      F  Speed      H  Hide      R  Replay      M  Map"
	hud.add_child(atlas)
	atlas.world = world
	atlas.visible = false
	atlas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	atlas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	update_camera()
	add_child(opening)
	opening.finished.connect(end_opening)
	if not capture and DisplayServer.get_name() != "headless":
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
		until_request -= dt
		if until_request <= 0 and not capture:
			gemini.consider(world.observations())
			until_request = 5
		island.sync(world,dt*speed)
	var move := Vector3(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),0,
		float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
	if move.length() > 0 and not atlas.visible:
		selected = -1
		focus += move.normalized().rotated(Vector3.UP,yaw)*delta*distance*.55
		focus = focus.limit_length(108)
	update_camera()
	var state := "Paused" if stopped else "%d×" % speed
	top.text = "A V Y A K T A      /      %d lives      ·      %d %s      ·      %02d:%02d      %s      /      %s" % [world.agents.size(),world.rebirths,"rebirth" if world.rebirths == 1 else "rebirths",int(world.elapsed/60),int(world.elapsed)%60,state,gemini.status]
	top.text += "   /   "+world.tradition.yuga
	if atlas.visible:
		atlas.queue_redraw()
	info.visible = not atlas.visible and (selected >= 0 or world.flooding or world.rebirths > 0 or not world.fires.is_empty())
	if selected >= 0:
		var a: Dictionary = world.agents[selected]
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
	selected = -1
	focus = [Vector3(0,8,-5),Vector3.ZERO,Vector3(0,6,-8)][index]
	distance = [50.,143.,32.][index]
	pitch = [.08,1.13,.055][index]
	yaw = [0.,.4,-.42][index]
	update_camera()

func follow(index: int) -> void:
	selected = index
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

func _unhandled_input(e: InputEvent) -> void:
	if opening.running:
		if e is InputEventKey and e.pressed and e.keycode in [KEY_SPACE,KEY_ESCAPE]:
			opening.stop()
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

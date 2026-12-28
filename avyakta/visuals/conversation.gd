extends CanvasLayer
## Chat stays in memory for the current session. Only successful online
## turns for this same resident and life may be included in a later request.
var live := preload("res://ai/live.gd").new()
var voice := Button.new()
var voice_status := ""
var speaker := {}
var context := {}
var threads := {}
var pending := ""
var client
var _mouse := Input.MOUSE_MODE_VISIBLE
var _hud_hidden := false
var _old_process := Node.PROCESS_MODE_INHERIT
var _view := {}
var card := PanelContainer.new()
var title := Label.new()
var profile := Label.new()
var transcript := RichTextLabel.new()
var field := LineEdit.new()
var send := Button.new()
var local := CheckBox.new()
var status := Label.new()
var notice := Label.new()
var choices := HBoxContainer.new()
const GOLD := Color("ffcf81")
const JADE := Color("8ce8cd")
const CREAM := Color("fff5dc")
const MIST := Color("b8d1d5")

func box(tint:Color, radius:int, margin:int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(margin)
	return style

func label(row:Control, item:Label, font_size:int, tint:Color) -> void:
	row.add_child(item)
	item.add_theme_font_size_override("font_size",font_size)
	item.add_theme_color_override("font_color",tint)

func button(row:Control,item:Button,caption:String) -> void:
	row.add_child(item)
	item.text = caption
	item.focus_mode = Control.FOCUS_NONE
	item.add_theme_stylebox_override("normal",box(Color("1d414a"),6,10))
	item.add_theme_stylebox_override("hover",box(Color("315c61"),6,10))
	item.add_theme_color_override("font_color",CREAM)

func setup(gemini) -> void:
	hide()
	layer = 8
	client = gemini
	add_child(live)
	live.changed.connect(_voice_state)
	live.caption.connect(_caption)
	live.turn.connect(_spoken)
	client.reply.connect(_receive)
	var shade := ColorRect.new()
	shade.color = Color("02131c44")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(card)
	card.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	card.offset_left = -726
	card.offset_right = -48
	card.offset_top = -364
	card.offset_bottom = 364
	var paper := box(Color("081e2bfa"),14,26)
	paper.border_color = Color("dfaf61")
	paper.border_width_top = 3
	card.add_theme_stylebox_override("panel",paper)
	var column := VBoxContainer.new()
	card.add_child(column)
	column.add_theme_constant_override("separation",12)
	var head := HBoxContainer.new()
	column.add_child(head)
	label(head,title,28,GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var escape := Button.new()
	button(head,escape,"Esc    Close")
	escape.pressed.connect(close)
	label(column,profile,16,MIST)
	column.add_child(HSeparator.new())
	column.add_child(transcript)
	transcript.size_flags_vertical = Control.SIZE_EXPAND_FILL
	transcript.add_theme_font_size_override("normal_font_size",19)
	transcript.add_theme_constant_override("line_separation",4)
	transcript.scroll_following = true
	transcript.selection_enabled = true
	transcript.bbcode_enabled = false
	transcript.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(choices)
	choices.add_theme_constant_override("separation",10)
	for pair in [["Origins","How did our world begin?"],["Memory","What do you remember?"],["Danger","Is there danger nearby?"],["Self","Who are you?"]]:
		var pick := Button.new()
		button(choices,pick,pair[0])
		pick.pressed.connect(_suggest.bind(pair[1]))
	button(choices,voice,"Start voice")
	voice.pressed.connect(_toggle_voice)
	var composer := HBoxContainer.new()
	column.add_child(composer)
	composer.add_theme_constant_override("separation",10)
	composer.add_child(field)
	field.placeholder_text = "Ask a question…"
	field.max_length = 500
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.add_theme_font_size_override("font_size",19)
	field.add_theme_stylebox_override("normal",box(Color("163341"),6,13))
	field.text_submitted.connect(submit)
	button(composer,send,"  Send   ↵  ")
	send.pressed.connect(func(): submit(field.text))
	var foot := HBoxContainer.new()
	column.add_child(foot)
	label(foot,status,16,JADE)
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(local)
	local.text = "Local replies only"
	local.focus_mode = Control.FOCUS_NONE
	local.toggled.connect(func(_on): _status())
	label(column,notice,15,MIST)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _suggest(question:String) -> void:
	field.text = question
	field.grab_focus()
	field.caret_column = question.length()

func _toggle_voice() -> void:
	if live.active:
		live.stop()
		return
	if pending or local.button_pressed or not visible: return
	var error := live.start(client,context)
	if error: _voice_state(error)

func _voice_state(message:String) -> void:
	voice_status = message
	if visible: _refresh()

func _caption(question:String,answer:String) -> void:
	if not visible or not live.active: return
	_refresh()
	if question: _line("You   /   Mic",JADE,question)
	if answer: _line(speaker.name+"    ·    Gemini Live",GOLD,answer)

func _spoken(question:String,answer:String) -> void:
	if not visible or not live.active: return
	var turns:Array = threads[speaker.id].turns
	turns.append({"question":question if question else "Voice", "answer":answer if answer else "Audio reply", "source":"Gemini Live"})
	if turns.size()>8: turns.pop_front()
	_refresh()

func _status() -> void:
	voice.text = "Stop voice" if live.active else "Start voice"
	voice.disabled = local.button_pressed or not pending.is_empty()
	if live.active:
		status.text = voice_status
		notice.text = "Microphone session with Google   ·   Use headphones to avoid echoes. Stop voice or Esc ends capture. Sessions end after three minutes."
		return
	status.text = "Waiting for Gemini…" if pending else ("Local replies only" if local.button_pressed else client.chat_status())
	if voice_status and not local.button_pressed and not pending: status.text = voice_status
	notice.text = "Local replies are scripted. For voice, set GEMINI_API_KEY and restart the game." if not local.button_pressed else "Local replies are scripted. Microphone off. Chat stays in this session."
	if not local.button_pressed and not client.chat_status() in ["Gemini offline","Gemini disabled"]:
		notice.text = "Start voice sends microphone audio and resident details to Google for up to 3 minutes. Text chat sends prompts, resident details and up to 3 Gemini exchanges. Usage may incur charges."

func open(scene, a:Dictionary) -> void:
	if visible or a.is_empty(): return
	voice_status = ""
	speaker = a
	var w = scene.world
	_frame_speaker(scene,a.id)
	context = w.observations()[a.id]
	context.region = w.society.regions[a.region].name
	context.language = a.language
	context.culture = a.culture
	context.yuga = w.tradition.yuga
	context.mind = w.minds.observation(a)
	context.tradition = w.civilization.observation(a)
	context.visitor = "a traveller of unknown identity" if w.gifts.anonymous else "the avatar of the Source"
	context.disaster = w.disasters.message() if w.disasters.kind else ""
	if w.disasters.kind:
		context.distance_to_disaster_m = roundi(a.pos.distance_to(w.disasters.center))
	if threads.get(a.id,{}).get("life",-1) != a.life:
		threads[a.id] = {"life":a.life,"turns":[]}
	_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_hud_hidden = not scene.hud.visible
	scene.hud.hide()
	_old_process = scene.island.process_mode
	scene.island.process_mode = Node.PROCESS_MODE_DISABLED
	title.text = "%s    /    Life %d" % [a.name,a.life]
	profile.text = "%s    ·    %s    ·    %s    ·    %s Yuga    /    Time paused" % [context.stage,context.region,a.language,context.yuga]
	_refresh()
	show()
	field.grab_focus()

# Place the speaker in the open half of the picture. Reframe the actual
# character without changing the resident’s heading or simulation state.
func _frame_speaker(scene, id:int) -> void:
	var actor:Node3D = scene.island.people[id]
	var camera:Camera3D = scene.cam
	_view = {"camera":camera.transform,"fov":camera.fov,"marker":scene.marker.visible}
	scene.marker.hide()
	if scene.world.avatar.active:
		_view.avatar = scene.pilgrim.model.visible
		scene.pilgrim.model.hide()
	var height := actor.scale.y
	var face := actor.global_position+Vector3.UP*1.20*height
	var forward := actor.global_basis.z.normalized()
	var eye := face+height*(forward*2.83+Vector3.UP*.21)
	# Keep nearby scenery out of the portrait, including manifested lotuses
	# placed at the very feet of a speaker. Restore only what we hide here.
	_view.hidden = []
	var candidates:Array = scene.island.get_children()
	if scene.island.towns: candidates.append_array(scene.island.towns.structures)
	if scene.island.offerings: candidates.append_array(scene.island.offerings.flowers)
	for obj in candidates:
		if obj==actor or not obj is Node3D or not obj.visible: continue
		if obj.scene_file_path.is_empty() and not obj.has_meta("half"): continue
		var here:Vector3 = obj.global_position
		var path := Geometry3D.get_closest_point_to_segment(here,face,eye)
		var radius := 1.75 if obj.has_meta("half") or obj.scene_file_path.ends_with("tree.glb") else .61
		if Vector2(here.x-path.x,here.z-path.z).length()<=radius:
			obj.hide()
			_view.hidden.append(obj)
	camera.fov = 42.
	camera.position = eye
	camera.look_at(face)
	var aspect := get_viewport().get_visible_rect().size.aspect()
	var pan := .52*aspect*tan(deg_to_rad(camera.fov*.5))
	camera.rotate_object_local(Vector3.UP,-atan(pan))

func close() -> void:
	if not visible: return
	hide()
	pending = ""
	if live.active: live.stop()
	client.cancel_chat()
	field.release_focus()
	field.clear()
	Input.mouse_mode = _mouse
	var scene = get_parent()
	scene.cam.transform = _view.camera
	scene.cam.fov = _view.fov
	scene.marker.visible = _view.marker
	for obj in _view.hidden:
		if is_instance_valid(obj): obj.show()
	_view.hidden.clear()
	if _view.has("avatar"): scene.pilgrim.model.visible = _view.avatar
	scene.hud.visible = not _hud_hidden
	scene.island.process_mode = _old_process
	speaker = {}
	context = {}

func _input(event:InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()

func _line(who:String, tint:Color, line:String) -> void:
	transcript.push_color(tint)
	transcript.add_text(who+"\n")
	transcript.pop()
	transcript.push_color(CREAM)
	transcript.add_text(line+"\n\n")
	transcript.pop()

func _refresh() -> void:
	var turns:Array = threads[speaker.id].turns
	transcript.clear()
	if turns.is_empty() and not pending:
		_line(speaker.name+"    ·    Local greeting",GOLD,"I’m %s, from %s. What brings you here?"%[speaker.name,context.region])
	for turn in turns:
		_line("You",JADE,turn.question)
		_line(speaker.name+"    ·    "+turn.source,GOLD,turn.answer)
	if pending:
		_line("You",JADE,pending)
	var free := pending.is_empty() and not live.active
	field.editable = free
	local.disabled = not free
	send.disabled = not free
	for b in choices.get_children():
		if b!=voice: b.disabled = not free
	_status()

func submit(text:String) -> void:
	if not visible or live.active or pending or text.strip_edges().is_empty(): return
	voice_status = ""
	pending = text.strip_edges().left(500)
	field.clear()
	var online := []
	for turn in threads[speaker.id].turns:
		if turn.source=="Gemini":
			online.append({"question":turn.question,"answer":turn.answer})
	_refresh()
	var error:String = "Local only" if local.button_pressed else client.converse(context,online.slice(-3),pending)
	if error: _receive("",error)

func _receive(answer:String, error:String) -> void:
	if not visible or pending.is_empty(): return
	var source := "Gemini"
	if error or answer.is_empty():
		source = "Local" if local.button_pressed or error in ["Gemini offline","Gemini disabled"] else "Local  /  "+error
		answer = _local_reply(pending.to_lower())
	var turns:Array = threads[speaker.id].turns
	turns.append({"question":pending,"answer":answer,"source":source})
	if turns.size()>8: turns.pop_front()
	pending = ""
	_refresh()
	field.grab_focus()

func _local_reply(q:String) -> String:
	if q.contains("dream"):
		return context.mind.get("dream","") if context.mind.get("dream","") else "I cannot recall a dream yet."
	if q.contains("death") or q.contains("rebirth"):
		return context.tradition.get("death","I have yet to form a view about death.")
	if q.contains("who am i") or q.contains("avatar"):
		return context.tradition.get("avatar","I do not know yet.")
	if q.contains("belie") or q.contains("religion"):
		return context.tradition.get("belief","I am still wondering.")
	if q.contains("self") or q.contains("attached"):
		return context.mind.get("reflection","") if context.mind.get("reflection","") else "I have yet to ask what makes me who I am."
	if q.contains("danger") or q.contains("safe") or q.contains("earthquake") or q.contains("lightning") or q.contains("volcano"):
		if context.disaster: return "%s I’m %d metres from the centre."%[context.disaster,context.distance_to_disaster_m]
		if context.fire_distance!=null: return "A tree is burning about %d metres from me. Stay clear of the flames."%roundi(context.fire_distance)
		return "The pools are rising. Head for dry ground." if context.flooding else "I keep away from the pools. The closest is about %d metres from me."%roundi(context.danger_distance)
	if q.contains("remember") or q.contains("memory") or q.contains("past"):
		return "What stays with me? "+speaker.memory.front() if speaker.memory else "I have no clear memory yet. Will you tell me a story?"
	if q.contains("begin") or q.contains("creat") or q.contains("story") or q.contains("origin") or q.contains("narayana"):
		return context.creation_story
	if q.contains("hungr") or q.contains("food") or q.contains("fruit") or q.contains("feel"):
		return "I’m hungry. Could you spare some fruit?" if speaker.hunger>=.52 else "I’ve eaten enough for now. I have %d fruit with me."%speaker.food
	if q.contains("who are") or q.contains("name") or q.contains("where") or q.contains("hello"):
		return "My name is %s. I live in %s and speak %s. My people tell a story about the beginning. Have you heard it?"%[speaker.name,context.region,speaker.language]
	return "I don’t know how to answer that. You could ask about my memories, food, danger or how the world began."

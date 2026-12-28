extends SceneTree
func _initialize() -> void:
	run.call_deferred()

func key(s,code:int) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	s._unhandled_input(event)

func shot(name_:String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://"+name_+".png")

func run() -> void:
	var s = load("res://main.tscn").instantiate()
	s.gemini.free()
	s.gemini = preload("res://tests/test_conversation.gd").Fake.new()
	root.add_child(s)
	s.set_process(false)
	s.gemini._limit = 5
	s.gemini._ledger = "user://scene-chat-%d.json"%OS.get_process_id()
	s._process(.1)
	var w = s.world
	var chat = s.dialogue
	var d = w.disasters
	var time:float = w.elapsed
	s.follow(2)
	key(s,KEY_ENTER)
	assert(chat.visible and chat.speaker.id==2 and not s.hud.visible)
	key(s,KEY_7)
	key(s,KEY_Y)
	s._process(.1)
	assert(w.elapsed==time and d.kind=="" and not s.maya.visible)
	chat.field.text = "How did our world begin?"
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	root.push_input(enter)
	await process_frame
	var turns:Array = chat.threads[2].turns
	assert(turns.size()==1 and turns[0].source.begins_with("Local"))
	assert(turns[0].answer==w.tradition.story(w.agents[2]))
	await shot("conversation")
	chat.submit("Is there danger nearby?")
	chat.submit("[color=red]Hello[/color]")
	assert(chat.transcript.get_parsed_text().contains("[color=red]"))
	for i in 9: chat.submit("What do you remember?")
	assert(turns.size()==8)
	s.gemini.key_available = true
	chat.submit("What do you know of the One?")
	assert(not chat.pending.is_empty() and not chat.field.editable)
	var payload = JSON.parse_string(s.gemini.posts[0].contents[0].parts[0].text)
	assert(payload.resident.name==w.agents[2].name and payload.earlier.is_empty())
	var answer := {"candidates":[{"finishReason":"STOP","content":{"parts":[{"text":"I see many waves."}]}}]}
	s.gemini._chat.request_completed.emit(0,200,[],JSON.stringify(answer).to_utf8_buffer())
	assert(chat.field.editable and turns.back().source=="Gemini" and turns.back().answer=="I see many waves.")
	chat.local.button_pressed = true
	chat.submit("hello")
	assert(s.gemini.posts.size()==1)
	chat.local.button_pressed = false
	chat.submit("And the sea?")
	payload = JSON.parse_string(s.gemini.posts[1].contents[0].parts[0].text)
	assert(payload.earlier.size()==1 and payload.earlier[0].answer=="I see many waves.")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	root.push_input(esc)
	assert(not chat.visible and s.hud.visible and s.gemini._chat==null)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(s.gemini._ledger))
	s.gemini.key_available = false
	s.follow(3)
	key(s,KEY_ENTER)
	assert(chat.threads[3].turns.is_empty())
	key(s,KEY_ESCAPE)
	s.follow(2)
	key(s,KEY_ENTER)
	assert(chat.threads[2].turns.size()==8)
	key(s,KEY_ESCAPE)
	w.agents[2].life+=1
	key(s,KEY_ENTER)
	assert(chat.threads[2].turns.is_empty())
	key(s,KEY_ESCAPE)
	w.agents[2].life-=1
	for i in 3:
		key(s,KEY_7+i)
		assert(d.kind==d.CYCLE[i] and s.warnings.banner.visible and d.age<0.)
		w.advance(-d.age+[1.6,1.1,3.2][i])
		s._process(0.)
		assert(s.warnings.effects.visible and s.warnings.audio.stream!=null)
		await shot(d.kind)
		w.advance(d.duration-d.age)
		s._process(0.)
		assert(not s.warnings.effects.visible and not s.warnings.banner.visible)
	key(s,KEY_P)
	w.agents[5].pos = w.avatar.pos
	key(s,KEY_ENTER)
	assert(chat.visible and chat.speaker.id==5)
	key(s,KEY_ESCAPE)
	key(s,KEY_P)
	key(s,KEY_L)
	key(s,KEY_C)
	key(s,KEY_L)
	key(s,KEY_ENTER)
	key(s,KEY_9)
	assert(not chat.visible and not s.world.disasters.enabled)
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
	s.queue_free()
	for i in 4: await process_frame
	print("PASS conversation, input, isolation, hazard controls and effects")
	quit()

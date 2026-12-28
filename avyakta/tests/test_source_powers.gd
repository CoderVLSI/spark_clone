extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func key(s,code:int) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	s._unhandled_input(event)

func shot(title:String) -> void:
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://"+title+".png")

func run() -> void:
	var s = load("res://main.tscn").instantiate()
	root.add_child(s)
	s.set_process(false)
	s.gemini._limit = 0
	var w = s.world
	assert(w.minds.enabled and w.civilization.enabled and w.geology.enabled and w.gifts.enabled)
	w.advance(7.)
	s.island.sync(w,1.)
	s.follow(2)
	var a:Dictionary = w.agents[2]
	var time:float = w.elapsed
	key(s,KEY_O)
	s._process(.1)
	assert(s.source.visible and is_equal_approx(w.elapsed,time))
	a.hp = .15
	key(s,KEY_1)
	assert(a.hp==1. and a.hunger==0.)
	key(s,KEY_2)
	assert(w.minds.lives[2].count>0)
	key(s,KEY_3)
	assert(w.gifts.vows[2]==a.life)
	key(s,KEY_4)
	key(s,KEY_5)
	assert(a.known.size()==w.trees.size())
	await shot("source")
	key(s,KEY_6)
	assert(w.gifts.anonymous)
	var before:int = w.civilization.towns[a.region].petition
	key(s,KEY_1)
	assert(w.civilization.towns[a.region].petition==before)
	key(s,KEY_ESCAPE)
	assert(not s.source.visible and s.island.offerings.flowers.size()==1)
	a.hunger=.99
	w.gifts.tick(w)
	assert(w.gifts.offerings==1)
	var path := "user://powers-%d.save"%OS.get_process_id()
	assert(s.Archive.save(w,path))
	var twin := preload("res://sim/world.gd").new()
	twin.setup(108)
	assert(s.Archive.restore(twin,path))
	assert(s.Archive.snapshot(twin)==s.Archive.snapshot(w))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var births:int = w.rebirths
	a.hp = -1.
	w._live(a)
	assert(w.gifts.returns==1 and a.hp==1. and a.pos==w.avatar.SPAWN and w.rebirths==births)
	assert(not w.gifts.vows.has(a.id))
	a.hp = -1.
	w._live(a)
	assert(w.agents[2].life==a.life+1 and w.rebirths==births+1)
	key(s,KEY_U)
	assert(s.inquiry.visible and s.inquiry.worlds.size()==4)
	s._process(.12)
	key(s,KEY_4)
	assert(s.inquiry.choice==3 and time==w.elapsed)
	key(s,KEY_ESCAPE)
	key(s,KEY_ENTER)
	assert(s.dialogue.visible and s.dialogue.context.mind.has("state") and s.dialogue.context.tradition.has("belief"))
	s.dialogue._toggle_voice()
	assert(not s.dialogue.live.active)
	key(s,KEY_ESCAPE)
	s.queue_free()
	for i in 4: await process_frame
	print("PASS Source menu, four worlds, resurrection, teaching, healing, gifts, anonymity, save and chat context")
	quit()

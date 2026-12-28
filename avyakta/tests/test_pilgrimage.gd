extends SceneTree
const World = preload("res://sim/world.gd")
const Archive = preload("res://sim/archive.gd")
const Pilgrimage = preload("res://sim/pilgrimage.gd")
var actions := Pilgrimage.new()

func _world():
	var w := World.new()
	w.setup(108)
	w.avatar.active = true
	w.avatar.journey = {"travel":{"stories":{},"pick":1}}
	return w

func _stock(w) -> int:
	var total := int(not w.avatar.journey.travel.get("parcel",{}).is_empty())
	for n in w.fruit: total += n
	return total

func _roundtrip(w):
	var path := "user://test-pilgrimage-%d.save"%OS.get_process_id()
	assert(Archive.save(w,path))
	var clone = _world()
	assert(Archive.restore(clone,path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return clone

func _contracts() -> void:
	var w = _world()
	# Seed independent hunger conditions for the receiving communities.
	for a in w.agents: a.hunger = .1
	for i in 4:
		w.agents[i].region = i
		w.agents[i].hunger = .7
	w.agents[4].region = 1
	w.agents[4].hunger = .98
	w.agents[4].food = 1
	w.agents[5].region = 1
	w.agents[5].hunger = .87
	var total := _stock(w)
	var rng:int = w._rng.state
	var before:Dictionary = Archive.snapshot(w).duplicate(true)
	assert("Tirava" in actions.hint(w,1))
	assert(actions.hint(w)=="")
	assert(actions.contract(w,0)=="" and actions.contract(w,5)=="")
	assert(Archive.snapshot(w)==before)
	assert("Tirava" in actions.contract(w,1))
	assert(_stock(w)==total and w.avatar.journey.travel.pick==2)
	assert("Tirava" in actions.hint(w))
	assert("Tirava" in actions.contract(w,3))
	assert(_stock(w)==total)
	w = _roundtrip(w)
	assert("Fed" in actions.contract(w,2))
	assert(is_equal_approx(w.agents[5].hunger,.37))
	assert(w.agents[4].hunger==.98 and w.agents[1].hunger==.7)
	assert("Amara" in w.agents[5].memory[0])
	assert(w.agents[5].memory[0] in w.agents[5].highlights)
	assert(_stock(w)==total-1 and w.shares==0 and w.avatar.gifts==0)
	var travel:Dictionary = w.avatar.journey.travel
	assert(travel.parcel.is_empty() and travel.deliveries==1)
	# Next destination rotates. If its needs change, reroute existing cargo.
	assert("Soma" in actions.contract(w,1))
	w.agents[2].hunger = .1
	assert("Vela" in actions.contract(w,3))
	assert(travel.parcel.target==4 and _stock(w)==total-1)
	w.agents[3].hunger = .1
	w.agents[1].hunger = .1
	w.agents[5].hunger = .1
	assert("Keep" in actions.contract(w,4))
	assert(_stock(w)==total-1 and travel.deliveries==1)
	w.agents[3].hunger = .4
	assert("Fed" in actions.contract(w,4))
	assert(w.agents[3].hunger==0 and travel.deliveries==2)
	assert(_stock(w)==total-2 and w._rng.state==rng)
	assert("No other" in actions.contract(w,1))
	w.fruit.fill(1)
	w.agents[1].hunger = .9
	assert("No spare" in actions.contract(w,1))
	assert(travel.parcel.is_empty() and _stock(w)==w.fruit.size())

func _stories() -> void:
	var w = _world()
	assert("Collect" in actions.share(w))
	var travel:Dictionary = w.avatar.journey.travel
	travel.stories[1] = "Amara\n"+w.tradition.story(w.agents[2])
	travel.stories[3] = "Soma\n"+w.tradition.story(w.agents[1])
	for a in w.agents: a.pos = Vector2(8,20)
	assert("within" in actions.share(w))
	var listener:Dictionary = w.agents[0]
	listener.pos = w.avatar.pos
	var teacher:String = listener.teacher_key
	var tale:int = listener.tale
	assert("sleeping sea" in actions.share(w))
	assert(listener.memory[0] in listener.highlights and "Amara" in listener.memory[0])
	assert("already" in actions.share(w) and travel.retellings==1)
	travel.pick = 0
	assert("Soma" in actions.share(w) and travel.retellings==2)
	assert(listener.teacher_key==teacher and listener.tale==tale)
	w = _roundtrip(w)
	assert("all your stories" in actions.share(w))
	w.agents[0].life += 1
	assert("Amara" in actions.share(w))
	assert(w.avatar.journey.travel.retellings==3)

func _guards() -> void:
	for trial in [false,true]:
		var w = _world()
		w.avatar.active = trial
		if trial: w.configure("scripted")
		w.avatar.journey.travel.stories[1] = "Amara\nA story."
		w.agents[0].pos = w.avatar.pos
		var before:Dictionary = Archive.snapshot(w).duplicate(true)
		assert(actions.contract(w,1)=="" and actions.share(w)=="")
		assert(Archive.snapshot(w)==before)

func _init() -> void:
	_contracts()
	_stories()
	_guards()
	print("PASS conserved deliveries, rotating destinations, rerouting, saved tales and trial isolation")
	quit()

extends SceneTree
const World = preload("res://sim/world.gd")
const Archive = preload("res://sim/archive.gd")

func _init() -> void:
	for kind in ["earthquake","lightning","volcano"]:
		_impact(kind)
	_clock()
	_restore()
	print("PASS disaster warnings, flight, damage, fire, rebirth, recovery, trial isolation and persistence")
	quit()

func _impact(kind:String) -> void:
	var w := World.new()
	w.setup(108)
	var d = w.disasters
	assert(not d.trigger(w,kind))
	d.enabled = true
	assert(not d.trigger(w,"invalid"))
	assert(d.trigger(w,kind) and d.kind==kind and d.age<0.)
	assert(not d.trigger(w,kind) and d.center in w.trees and d.message()!="")
	var escapee:Dictionary = w.agents[1]
	escapee.pos = d.center
	w.advance(.1)
	assert(escapee.action=="flee" and escapee.pos!=d.center)
	assert(kind in str(escapee.highlights))
	w.advance(-d.age-.1)
	assert(d.damage_rate(d.center)==0. and w.fires.is_empty())
	var lost:Dictionary = w.agents[0]
	lost.pos = d.center
	lost.hp = .001
	var key := "%d:%d"%[lost.id,lost.life]
	w.advance(.1)
	assert(d.age==0. and d.damage_rate(d.center)>0.)
	assert(d.damage_rate(d.center+Vector2.RIGHT*(d.radius+1))==0.)
	assert(w.deaths.get(kind,0)>0 and w.lineage.records[key].cause==kind)
	assert(kind in str(w.lineage.records[key].memories))
	assert(w.agents[0].life>lost.life)
	w.avatar.active = true
	w.avatar.pos = d.center
	w.avatar.health = .001
	assert(kind in w.avatar.tick(w,.1) and w.avatar.lives==2)
	if kind=="earthquake": assert(w.fires.is_empty())
	else: assert(d.center in w.fires and w.fruit[w.trees.find(d.center)]==0)
	if kind=="lightning":
		for i in 2:
			w.advance(.3)
			assert(d.damage_rate(d.center)==0.)
			w.advance(.7)
			assert(d.damage_rate(d.center)>0.)
	w.advance(d.duration-d.age)
	assert(d.kind=="" and d.message()=="" and d.damage_rate(d.center)==0.)

func _clock() -> void:
	var w := World.new()
	w.setup(108)
	w.disasters.enabled = true
	w.advance(41.9)
	assert(w.disasters.kind=="")
	for kind in ["earthquake","lightning","volcano"]:
		w.advance(.1)
		assert(w.disasters.kind==kind and w.disasters.age<0.)
		w.advance(41.9)
	assert(w.disasters.kind=="")
	w.setup(108)
	w.configure("scripted")
	w.disasters.enabled = true
	w.disasters.next_tick = 1
	w.advance(.5)
	assert(not w.disasters.trigger(w,"lightning") and w.disasters.kind=="")

func _restore() -> void:
	var path := "user://disaster-test-%d.save"%OS.get_process_id()
	var w := World.new()
	w.setup(108)
	w.disasters.enabled = true
	assert(w.disasters.trigger(w,"volcano"))
	w.advance(5.8)
	assert(Archive.save(w,path))
	var copy := World.new()
	copy.setup(108)
	assert(Archive.restore(copy,path))
	w.advance(1.3)
	copy.advance(1.3)
	assert(Archive.snapshot(copy)==Archive.snapshot(w))
	# Previous v4 snapshots had no clock. Migrate without disturbing residents.
	var old := Archive.snapshot(w)
	old.erase("disasters")
	var payload := var_to_bytes(old)
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	digest.update(payload)
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_buffer(digest.finish())
	file.store_buffer(payload)
	file.close()
	assert(Archive.restore(copy,path) and copy.agents==w.agents)
	assert(copy.disasters.kind=="" and not copy.disasters.enabled)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

extends SceneTree
const World = preload("res://sim/world.gd")
const Archive = preload("res://sim/archive.gd")

# Identical local input and intention. Only the actuator intervention differs.
func counterfactual(kind: String) -> Dictionary:
	var w := World.new()
	w.setup(18)
	w.configure("adaptive")
	var a: Dictionary = w.agents[0]
	a.pos = Vector2(0,20)
	a.facing = Vector2.DOWN
	a.hunger = .25
	a.food = 0
	var obs: Dictionary = w.trial.Mind.observe(w,a)
	for key in ["trees","plots","deer","others","dangers"]:
		obs[key] = []
	var state := {}
	var plan: Dictionary = w.trial.Mind.choose(state,obs,"adaptive")
	assert(plan.action=="explore")
	w.trial.orders[0] = {"issued":plan.action,"kind":kind,"target":plan.target,
		"recipient":-1,"prediction":plan.prediction}
	w.trial.minds[0] = state
	var before: Dictionary = state.duplicate(true)
	for i in 10:
		w._ticks = i+1
		w.elapsed = .1*w._ticks
		w.trial.act(w,a)
	w.trial.evaluate(w,a)
	assert(state.issued=="explore" and state.episodes.size()==1)
	return {"before":before,"after":a.pos,"credit":state.agency,"score":w.results().agency_brier}

func _init() -> void:
	var control := counterfactual("executed")
	var stopped := counterfactual("blocked")
	var delayed := counterfactual("delayed")
	var drift := counterfactual("replaced")
	assert(control.before==stopped.before and stopped.before==delayed.before and delayed.before==drift.before)
	assert(control.after.is_equal_approx(Vector2(0,22.2)))
	assert(stopped.after==Vector2(0,20) and delayed.after.is_equal_approx(Vector2(0,21.1)))
	assert(is_equal_approx(absf(drift.after.x),2.2))
	assert(control.credit>.9 and stopped.credit<.1 and drift.credit<.1)
	assert(delayed.score==null and delayed.credit>=.4 and delayed.credit<=.6)
	var w := World.new()
	var twin := World.new()
	w.setup(324)
	twin.setup(324)
	var original: Vector2 = w.trees[0]
	for obj in [w,twin]:
		obj.configure("adaptive",3,true,"none",18)
	w.advance(2.5)
	for i in 25: twin.advance(.1)
	assert(w.agents==twin.agents and w.trial.minds==twin.trial.minds)
	var saved := "user://research-test-%s.save"%OS.get_process_id()
	w.avatar.food = 3
	w.avatar.pos = Vector2(-7,7)
	assert(Archive.save(w,saved))
	twin.setup(108)
	assert(Archive.restore(twin,saved))
	assert(twin.avatar.food==3 and twin.avatar.pos==w.avatar.pos)
	assert(w.trial.minds==twin.trial.minds)
	for obj in [w,twin]:
		obj.advance(2.5)
	assert(w.trial.shifted and w.trees[0].is_equal_approx(Vector2(-original.x,original.y)))
	assert(w.fruit.max()<=4)
	assert(w.agents==twin.agents and w.trial.minds==twin.trial.minds and w.results()==twin.results())
	var r := w.results()
	assert(r.predictions==r.executed+r.delayed+r.replaced+r.blocked)
	assert(r.delayed>0 and r.replaced>0 and r.blocked>0 and r.executed>0)
	assert(w.trial.scores.binary==r.executed+r.blocked+r.replaced)
	assert(r.agency_brier>=0 and r.agency_brier<=1)
	var state: Dictionary = w.trial.minds[0]
	assert(not state.has("kind") and state.episodes.size()>0)
	w.agents[0].age = 10000
	w.advance(.2)
	assert(not w.trial.minds.has(0))
	w.advance(.9)
	assert(w.trial.minds[0].episodes.is_empty())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(saved))
	print("PASS paired replay, save/resume mid-decision, shock, independent agency scoring and rebirth")
	quit()

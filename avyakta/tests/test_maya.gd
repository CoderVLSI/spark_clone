extends SceneTree
const Study = preload("res://sim/maya.gd")
const Learner = preload("res://sim/cognition/route_learner.gd")

func _init() -> void:
	var association := Learner.new("association")
	var inquiry := Learner.new("inquiry")
	for model in [association,inquiry]:
		assert(model.estimate("Aloss")==.5)
		model.observe("A",false,false)
		assert(is_equal_approx(model.estimate("Aloss"),2./3.))
		assert(is_equal_approx(model.estimate("Akeep"),1./3.))
		assert(model.estimate("Bloss")==.5)
	assert(inquiry.weight("Aloss")==.5)
	for i in 12:
		inquiry.observe("B",true,true)
	for i in 4:
		inquiry.observe("B",false,false)
	assert(inquiry.weight("Bloss")>.5)
	assert(inquiry.estimate("Bloss")>.5)
	var s := Study.new()
	var control := Study.new()
	s.setup(998)
	control.setup(998,true)
	var snapshot: Dictionary = s.world.agents[0].duplicate(true)
	var failures := 0
	for j in Study.ROUNDS:
		assert(s.step() and control.step())
		for i in 3:
			var index := j*3+i
			var m: Array = s.rows[index]
			var c: Array = control.rows[index]
			assert(m.slice(4,8)==c.slice(4,8))
			assert(m[8]==m[6] and m[9]==m[7] and c[8]==0 and c[9]==0)
			assert(m[10]==c[10] and m[11]==c[11])
			assert(s.audit[index][10]==control.audit[index][10])
			if i==0:
				assert(m[12]==m[4])
				failures += m[6]+m[7]
		assert(s.deaths==failures and s.world.rebirths==failures and s.world.deaths.fire==failures)
		assert(control.world.rebirths==0 and s.world.agents[0].hp==snapshot.hp)
	assert(not s.step() and s.rows.size()==72 and failures>0)
	assert(s.world.lineage.records.size()==100+failures and s.world.agents.size()==100)
	var rows := s.rows.duplicate(true)
	s.setup(998)
	while s.step(): pass
	assert(rows==s.rows)
	print("PASS matched observations, belief updates, mortality, safe observer, handoff and exact replay")
	quit()

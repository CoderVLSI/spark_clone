extends RefCounted
## A staged local observation task. A private island supplies actual resident
## life transitions. Only the two couriers step, leaving the witness unharmed.
const World = preload("res://sim/world.gd")
const Learner = preload("res://sim/cognition/route_learner.gd")
const Sight = preload("res://sim/cognition/observation.gd")
const ROUNDS := 24
const LABELS := ["Unexposed","Association","Inquiry"]
const HEAD := ["seed","mode","round","arm","rich","danger","loss_a","loss_b","death_a","death_b","risk_a","risk_b","choice","earned"]
const AUDIT := ["seed","mode","round","arm","keep_a","keep_b","recent_loss_a","recent_loss_b","recent_keep_a","recent_keep_b","handoff","switches","return_a","return_b"]
var world := World.new()
var rng := RandomNumberGenerator.new()
var number := 0
var mode := "Mortality"
var completed := 0
var learners := []
var arms := []
var rows := []
var audit := []
var rich := ""
var first_danger := ""
var last := ""
var deaths := 0

func setup(seed_value: int, cargo := false) -> void:
	number = seed_value
	mode = "Lost cargo" if cargo else "Mortality"
	world.setup(number)
	rng.seed = number ^ 74239
	first_danger = "A" if rng.randf()<.5 else "B"
	rich = "—"
	rows.clear()
	audit.clear()
	arms.clear()
	learners.clear()
	completed = 0
	deaths = 0
	last = "Two routes, no previous journeys. Each observer starts with the same estimates."
	var witness: Dictionary = world.agents[0]
	witness.pos = Vector2(0,20)
	for i in Learner.POLICIES.size():
		learners.append(Learner.new(Learner.POLICIES[i]))
		arms.append({"label":LABELS[i],"risk_a":.5,"risk_b":.5,"keep_a":.5,"keep_b":.5,
			"choice":"—","earned":0,"switches":0,"history":[]})

func frame() -> Dictionary:
	return {"seed":number,"round":completed,"mode":mode,"arms":arms,"last":last,"deaths":deaths,"rich":rich}

func _journey(index: int, lost: bool) -> Dictionary:
	# Place couriers at two unobstructed stations. Fresh neutral physiology
	# prevents starvation, ageing and previous exposures from changing a trial.
	var a: Dictionary = world.agents[index]
	var life: int = a.life
	a.pos = Vector2(-5 if index==1 else 5,24)
	a.age = minf(a.age, a.lifespan-2.)
	a.hunger = .2
	a.hp = 1.
	a.action = "rest"
	a.next = INF
	# The staged exposure starts inside the fire. Suppress the free-island
	# entry reflex so couriers remain at their assigned station.
	a.hot = lost and mode=="Mortality"
	a.war_wound = false
	var witness: Dictionary = world.agents[0]
	var visible := Sight.visible(witness.pos,a.pos,10.+6.*witness.genes.perception)
	world.fires.clear()
	if lost and mode=="Mortality":
		world.fires.append(a.pos)
	for tick in 10:
		world._live(a)
		if world.agents[index].life!=life: break
	world.fires.clear()
	var same: bool = world.agents[index].life==life
	if not same: deaths += 1
	return {"visible":visible,"same":same,"delivery":same and not lost}

func _caption(event: Dictionary) -> String:
	if not event.same: return "carrier died"
	return "delivered" if event.delivery else "cargo lost"

func step() -> bool:
	if completed>=ROUNDS: return false
	completed += 1
	world.elapsed = completed
	world._ticks = completed*10
	var danger := first_danger if completed<=12 else ("B" if first_danger=="A" else "A")
	rich = "A" if rng.randf()<.5 else "B"
	var pa := .75 if danger=="A" else .10
	var pb := .75 if danger=="B" else .10
	var a := _journey(1,rng.randf()<pa)
	var b := _journey(2,rng.randf()<pb)
	last = "A   %s      /      B   %s      ·      Three fruit on %s, two on the other route."%[_caption(a),_caption(b),rich]
	for i in learners.size():
		var mind: Learner = learners[i]
		if a.visible: mind.observe("A",a.delivery,a.same)
		if b.visible: mind.observe("B",b.delivery,b.same)
		var arm: Dictionary = arms[i]
		arm.risk_a = mind.estimate("Aloss")
		arm.risk_b = mind.estimate("Bloss")
		arm.keep_a = mind.estimate("Akeep")
		arm.keep_b = mind.estimate("Bkeep")
		arm.history.append(arm.risk_a-arm.risk_b)
		var choice := mind.choose(rich)
		arm.switches += int(completed>1 and arm.choice!=choice)
		arm.choice = choice
	# Draw new outcomes after all three decisions. They never train the learner.
	var returns := {"A":int(rng.randf()>=pa),"B":int(rng.randf()>=pb)}
	for i in arms.size():
		var arm: Dictionary = arms[i]
		var mind: Learner = learners[i]
		var fruit: int = returns[arm.choice]*(3 if arm.choice==rich else 2)
		arm.earned += fruit
		var prefix := [number,"mortality" if mode=="Mortality" else "cargo",completed,mind.policy]
		rows.append(prefix+[rich,danger,int(not a.delivery),int(not b.delivery),int(not a.same),int(not b.same),
			arm.risk_a,arm.risk_b,arm.choice,fruit])
		audit.append(prefix+[arm.keep_a,arm.keep_b,mind.weight("Aloss"),mind.weight("Bloss"),
			mind.weight("Akeep"),mind.weight("Bkeep"),mind.choose(rich,true),arm.switches,returns.A,returns.B])
	return true

static func write_table(path: String, header: Array, data: Array) -> bool:
	if FileAccess.file_exists(path): return false
	var f := FileAccess.open(path,FileAccess.WRITE)
	if not f: return false
	var ok := f.store_csv_line(header)
	for row in data:
		var fields := PackedStringArray()
		for item in row:
			fields.append("%.12f"%item if item is float else str(item))
		ok = ok and f.store_csv_line(fields)
	f.flush()
	ok = ok and f.get_error()==OK
	f.close()
	return ok

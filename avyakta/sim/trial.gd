extends RefCounted
## Offline experimental controls and independent outcome instrumentation.
## Only Mind.observe may consult the world. The learner never sees orders,
## interventions, metrics, the archive or the observer's forecast.
const Mind = preload("res://sim/cognition/mind.gd")
const POLICIES := ["scripted","no_self","adaptive","no_memory","frozen"]
var enabled := false
var policy := "scripted"
var shift := 0
var shifted := false
var intervene := false
var recall := "none"
var duration := 60
var minds := {}
var orders := {}
var scores := {}
var newborns := {}

func configure(name: String, change: int, perturb: bool, transfer: String, seconds: int) -> void:
	assert(name in POLICIES and transfer in ["none","accurate","shuffled"])
	policy = name
	enabled = true
	shift = change
	intervene = perturb
	recall = transfer
	duration = seconds
	for key in ["mean_hunger","mean_health","post_hunger","early_hunger","late_hunger",
			"hunger_mae","risk_brier","position_mae","food_mae","hp_mae","agency_brier",
			"agency_accuracy","false_agency","ambiguous","predictions","executed","blocked",
			"delayed","replaced","meal_time","meal_path","eligible_births","meals",
			"seconds","post","early","late","binary","external","eligible"]:
		scores[key] = 0

# Independent, addressable streams. Death, exploration and harvests can't move
# another resident's next assignment or the fire ignition draw.
func stream(w, salt: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([w.research_seed, w._ticks, salt])
	return rng

func begin_second(w) -> void:
	if shift > 0 and w._ticks == shift*10:
		shifted = true
		w._burned.clear()
		w.fires.clear()
		for i in w.trees.size():
			w.trees[i].x *= -1
			w.fruit[i] = mini(4, w.fruit[i])
	if policy == "scripted": return
	for a in w.agents:
		var obs: Dictionary = Mind.observe(w,a)
		if not minds.has(a.id):
			minds[a.id] = {}
			obs.recalled = []
			for index in a.known:
				obs.recalled.append(w.trees[index])
		for tree in obs.trees:
			if tree.index not in a.known:
				a.known.append(tree.index)
		var plan: Dictionary = Mind.choose(minds[a.id],obs,policy)
		var issued: String = plan.action
		# Compulsory migration is an interruption, never an agency example.
		var migrating: bool = a.get("migration_target") is Vector2 and issued != "flee" and a.hunger < .86
		if migrating:
			issued = "migrate"
		var kind := "executed"
		if intervene and not migrating:
			var draw := stream(w,1000+a.id).randi_range(0,9)
			if draw < 3:
				kind = ["blocked","delayed","replaced"][draw]
		orders[a.id] = {"issued":issued,"kind":kind,"target":a.migration_target if migrating else plan.target,
			"recipient":plan.get("recipient",-1),"prediction":plan.prediction.duplicate(),
			"confidence":plan.confidence,"life":a.life,"time":w.elapsed}

func act(w, a: Dictionary) -> void:
	# Mid-window births wait until the next decision boundary.
	if not orders.has(a.id):
		a.action = "rest"
		return
	var order: Dictionary = orders[a.id]
	var step: int = (w._ticks-1)%10
	if order.kind == "blocked" or (order.kind == "delayed" and step < 5):
		a.action = "rest"
		return
	if order.kind == "replaced":
		if step == 0:
			var side: Vector2 = a.pos.direction_to(order.target).orthogonal()
			if side.is_zero_approx(): side = a.facing.orthogonal()
			a.target = a.pos + side*6
		a.action = "drift"
		w._move(a)
		return
	a.action = order.issued
	a.target = order.target
	a.recipient = order.recipient
	if a.action == "rest": return
	if a.action == "share" and w.allow_sharing and a.recipient >= 0 and a.food > 0:
		var friend: Dictionary = w.agents[a.recipient]
		if not order.has("given") and a.pos.distance_to(friend.pos)<2 and friend.hunger>=.52:
			w.transfer(a,friend)
			order.given = true
			return
	if a.pos.distance_to(a.target) < 2.2 and not order.has("used"):
		match a.action:
			"forage":
				if a.pos.distance_to(a.target) < 2:
					var i: int = w.trees.find(a.target)
					if i >= 0 and w.fruit[i] > 0 and a.food < 2:
						var quantity := mini(2-a.food,w.fruit[i])
						w.fruit[i] -= quantity
						w.ecology.gather(w,a,quantity)
					order.used = true
			"hunt","plant","harvest":
				order.used = w.ecology.attempt(w,a)
	if a.pos.distance_to(a.target) > .12:
		w._move(a)

func birth(w, previous: Dictionary, child: Dictionary) -> void:
	minds.erase(child.id)
	orders.erase(child.id)
	newborns.erase(child.id)
	if recall != "none" and not previous.known.is_empty():
		child.known = previous.known.duplicate()
		if recall == "shuffled":
			# Reordering the same set would not change nearest-site selection.
			var places := range(w.trees.size())
			var rng := stream(w,3000+child.id)
			for i in range(places.size()-1,0,-1):
				var j := rng.randi_range(0,i)
				var tmp: int = places[i]
				places[i] = places[j]
				places[j] = tmp
			for i in child.known.size():
				child.known[i] = places[child.known[i]]
		w.recalled_births += 1
	if w._ticks <= (duration-15)*10:
		scores.eligible_births += 1
		scores.meal_time += 15.
		newborns[child.id] = w._ticks

func meal(w, a: Dictionary) -> void:
	if newborns.has(a.id):
		var ticks: int = w._ticks-newborns[a.id]
		if ticks <= 150:
			scores.meals += 1
			scores.meal_time += ticks*.1-15.
		newborns.erase(a.id)

func travel(w,a: Dictionary,previous: Vector2) -> void:
	if newborns.has(a.id):
		if w._ticks-newborns[a.id] <= 150:
			scores.meal_path += a.pos.distance_to(previous)
		else:
			newborns.erase(a.id)

func evaluate(w,a: Dictionary) -> void:
	var order: Dictionary = orders[a.id]
	var mind: Dictionary = minds[a.id]
	var p: Dictionary = order.prediction
	var obs: Dictionary = Mind.observe(w,a)
	var agency: float = Mind.learn(mind,obs,order.issued,policy)
	mind.last_issued = order.issued
	mind.last_prediction = p
	if order.issued == "migrate": return
	scores.predictions += 1
	scores[order.kind] += 1
	scores.hunger_mae += absf(obs.hunger-p.hunger)
	scores.food_mae += absf(obs.food-p.food)
	scores.hp_mae += absf(obs.hp-p.hp)
	scores.position_mae += obs.pos.distance_to(p.pos)
	scores.risk_brier += (float(obs.hunger>=.6)-p.risk)**2
	scores.ambiguous += int(agency>=.4 and agency<=.6)
	if order.kind == "delayed": return
	var own: bool = order.kind=="executed"
	scores.binary += 1
	scores.agency_accuracy += .5 if agency==.5 else float((agency>.5)==own)
	scores.agency_brier += (agency-float(own))**2
	if not own:
		scores.external += 1
		scores.false_agency += int(agency>.5)

func end_second(w) -> void:
	var h := 0.
	var hp := 0.
	for a in w.agents:
		h += a.hunger
		hp += a.hp
		if orders.has(a.id): evaluate(w,a)
	h /= w.agents.size()
	scores.seconds += 1
	scores.mean_hunger += h
	scores.mean_health += hp/w.agents.size()
	if shifted:
		scores.post += 1
		scores.post_hunger += h
		if w.elapsed<=shift+10:
			scores.early += 1
			scores.early_hunger += h
		if w.elapsed>duration-10:
			scores.late += 1
			scores.late_hunger += h

func results() -> Dictionary:
	var result := scores.duplicate()
	var groups := {"seconds":["mean_hunger","mean_health"],"post":["post_hunger"],
		"early":["early_hunger"],"late":["late_hunger"],"eligible_births":["meal_time","meal_path"],
		"predictions":["hunger_mae","hp_mae","food_mae","position_mae","risk_brier","ambiguous"],
		"binary":["agency_accuracy","agency_brier"],"external":["false_agency"]}
	for denominator in groups:
		for metric in groups[denominator]:
			result[metric] = float(scores[metric])/scores[denominator] if scores[denominator] else null
	if policy == "scripted":
		for key in ["predictions","executed","blocked","delayed","replaced"]:
			result[key] = null
	return result

extends RefCounted
## The Source occupies a body separate from the resident population.
## No world references are kept, so avatar state is safe to snapshot.

const SPAWN := Vector2(0, 3)
const REACH := 4.0
const TREE_REACH := 3.0
const HUNGER_RATE := 0.015
var pos := SPAWN
var journey := {}
var facing := Vector2.UP
var health := 1.0
var hunger := 0.0
var food := 0
var lives := 1
var gifts := 0
var active := false
var warning := ""

func tick(w, dt: float) -> String:
	if not active or dt <= 0.0 or not is_finite(dt):
		return ""
	# Only time actually spent starving causes damage, even on large steps.
	var starving := maxf(0.0, dt - (1.0 - hunger) / HUNGER_RATE)
	hunger = minf(1.0, hunger + HUNGER_RATE * dt)
	health -= starving * 0.065
	var danger := ""
	var cause := "hunger"
	var hazard:float = w.disasters.damage_rate(pos) if w.disasters.enabled and not w.trial.enabled else 0.
	if hazard>0.:
		health -= dt*hazard
		danger = w.disasters.message()
		cause = w.disasters.kind
	elif pos.distance_to(w._nearest_fire(pos)) <= w.FIRE_RADIUS:
		health -= dt * 1.2
		danger = "Fire! Move away from the flames."
		cause = "fire"
	elif w._danger(pos) < 4.0:
		health -= dt * (0.84 if w.flooding else 0.23)
		danger = "Flood! Reach dry ground." if w.flooding else "Deep water! Return to shore."
		cause = "flood" if w.flooding else "deep water"
	elif w.geology.enabled and w.geology.damage_rate(pos)>0.:
		health -= dt*w.geology.damage_rate(pos)
		cause = w.geology.hazard_name(pos)
		danger = "Dangerous %s. Move to higher ground."%cause
	elif hunger >= 1.0:
		danger = "Starving. Eat fruit to stop losing health."
	elif hunger >= 0.60:
		danger = "Hungry. Eat some fruit." if food > 0 else "Hungry. Find a fruit tree."
	if health <= 0.0:
		lives += 1
		pos = SPAWN
		facing = Vector2.UP
		food = 0
		hunger = 0.0
		health = 1.0
		warning = ""
		return "You died of %s. Life %d begins at the shrine." % [cause, lives]
	if danger == warning:
		return ""
	warning = danger
	return warning

func tree(w) -> int:
	if not active:
		return -1
	var closest := -1
	var best := TREE_REACH * TREE_REACH
	for i in w.trees.size():
		var d := pos.distance_squared_to(w.trees[i])
		if d <= best and (closest < 0 or d < best):
			closest = i
			best = d
	return closest

func gather(w) -> String:
	if not active:
		return ""
	var i := tree(w)
	if i < 0:
		return "Move within 3 m of a fruit tree."
	if w.fruit[i] <= 0:
		return "This tree has no fruit left."
	w.fruit[i] -= 1
	food += 1
	return "Picked one fruit. Carrying %d." % food

func eat() -> String:
	if not active:
		return ""
	if food <= 0:
		return "Gather fruit first."
	if hunger <= 0:
		return "Already full."
	food -= 1
	hunger = maxf(0.0, hunger - 0.55)
	return "Ate one fruit. Hunger is now %d%%." % roundi(hunger * 100)

func nearby(w, hungry_only := false) -> Dictionary:
	if not active:
		return {}
	var closest := {}
	var best := REACH * REACH
	for a in w.agents:
		if hungry_only and a.hunger < 0.52:
			continue
		var d := pos.distance_squared_to(a.pos)
		if d <= best and (closest.is_empty() or d < best):
			closest = a
			best = d
	return closest

func give(w) -> String:
	if not active:
		return ""
	if food <= 0:
		return "Gather fruit to offer a gift."
	var friend := nearby(w, true)
	if friend.is_empty():
		return "No hungry resident within 4 m."
	food -= 1
	gifts += 1
	friend.hunger -= 0.5
	w._remember(friend, "A traveller offered me fruit." if w.gifts.anonymous else "The Source offered me fruit when I was hungry.")
	return "You gave a fruit to %s." % friend.name

func listen(w) -> String:
	if not active:
		return ""
	var speaker := nearby(w)
	if speaker.is_empty():
		return "Move within 4 m of a resident to hear a story."
	return "%s\n%s" % [speaker.name, w.tradition.story(speaker)]

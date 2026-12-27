extends SceneTree

const Avatar = preload("res://sim/avatar.gd")
const World = preload("res://sim/world.gd")

func _init() -> void:
	var w := World.new()
	w.setup(108)
	var a := Avatar.new()
	assert(a.pos == Vector2(0, 3) and a.facing == Vector2.UP)
	assert(a.health == 1.0 and a.lives == 1 and a.hunger == 0.0 and not a.active)
	a.pos = w.trees[0]
	var stock := w.fruit[0]
	a.food = 1
	a.hunger = 0.2
	assert(a.tree(w) == -1 and a.nearby(w).is_empty())
	assert(a.gather(w) == "" and a.eat() == "" and a.listen(w) == "" and a.give(w) == "")
	assert(a.tick(w, 99.0) == "" and a.food == 1 and a.hunger == 0.2 and w.fruit[0] == stock)
	a.active = true
	a.pos += Vector2.RIGHT * 3.1
	assert(a.tree(w) == -1)
	a.pos = w.trees[0] + Vector2.RIGHT * 3
	assert(a.tree(w) == 0)
	a.gather(w)
	assert(a.food == 2 and w.fruit[0] == stock - 1)
	w.fruit[0] = 0
	a.gather(w)
	assert(a.food == 2 and w.fruit[0] == 0)
	a.eat()
	a.eat()
	assert(a.hunger == 0 and a.food == 1)

	a.pos = a.SPAWN
	for resident in w.agents:
		resident.pos = a.pos + Vector2.RIGHT * 4.1
	assert(a.nearby(w).is_empty())
	a.give(w)
	assert(a.food == 1 and a.gifts == 0)
	var speaker: Dictionary = w.agents[0]
	var recipient: Dictionary = w.agents[1]
	speaker.pos = a.pos + Vector2.LEFT
	speaker.hunger = 0.2
	recipient.pos = a.pos + Vector2.RIGHT * 4
	recipient.hunger = 0.8
	assert(a.nearby(w).id == 0 and w.tradition.story(speaker) in a.listen(w))
	assert(recipient.name in a.give(w))
	assert(a.gifts == 1 and w.shares == 0 and a.food == 0)
	assert(is_equal_approx(recipient.hunger, 0.3) and "Source" in recipient.memory[0])
	assert(speaker.hunger == 0.2)

	assert("Hungry" in a.tick(w, 41))
	assert(a.tick(w, 1) == "")
	assert("Starving" in a.tick(w, 26) and a.health < 1)
	assert("died of hunger" in a.tick(w, 20))
	assert(a.lives == 2 and a.active and a.gifts == 1)
	a.pos = w.hazards[0]
	assert("water" in a.tick(w, 0.1))
	w.flooding = true
	assert("Flood" in a.tick(w, 0.1))
	assert("died of flood" in a.tick(w, 2.0))
	w.flooding = false
	a.pos = w.trees[1]
	w.fires.append(a.pos)
	a.food = 2
	a.facing = Vector2.RIGHT
	assert("Fire" in a.tick(w, 0.1))
	assert("died of fire" in a.tick(w, 1.0))
	assert(a.lives == 4 and a.health == 1.0 and a.hunger == 0.0 and a.food == 0)
	assert(a.pos == a.SPAWN and a.facing == Vector2.UP and w.rebirths == 0)
	print("PASS avatar interactions, range limits, gifts, stories, survival and return")
	quit()

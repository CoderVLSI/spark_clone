extends RefCounted
## Original island tales drawing on Chandogya 6 (clay and seed) and
## Vaishnava imagery. These are fictional retellings, not translated verses.
const STAGES := ["Child", "Youth", "Adult", "Elder"]
const TITLES := ["the hidden tree", "the river clay", "the sleeping sea"]
const TALES := [
	[
		"Before the first forest, all the trees slept in a seed. I opened one today. Where were the branches hiding?",
		"A tree rose from a seed so small I could barely see it. If the first tree slept in a seed, where did the first seed sleep?",
		"Before the world had a shape, its forests lay hidden in the One. When I plant a seed, I touch that beginning again.",
		"I split a seed and found no tree inside. I planted another and sat in its shade. What I could never see became a home for birds."
	],
	[
		"Before there were hills, the One rolled a ball of clay. A thumb made the valley. A tear filled it with water.",
		"The first potter made our bodies and the hills from one lump of clay. Which part of the clay learned to say I?",
		"The One shaped a thousand vessels. We gave each a name. When the river took my cup, I saw its red clay settle on the bank.",
		"My first cup cracked. I pressed the shards into a new wall. Long before the world had names, what we call ruin was still clay."
	],
	[
		"Before there were names, Narayana slept on a quiet sea. A lotus opened and the stars tumbled out like golden seeds.",
		"Narayana dreamed of a lotus on the first waters. A world opened in each petal. Do the people on the other petals see our stars?",
		"In the stillness before dawn, Narayana stirred. One sea rose in many waves, and each wave learned its own name. I heard mine in the surf.",
		"The first sea cradled Narayana. As a child I counted its waves. Now I listen for the water that stays when the last wave falls."
	]
]
const CODA := {
	"Satya": "We gather to listen beneath one tree.",
	"Treta": "We keep the tale alive beside the fire.",
	"Dvapara": "Two villages tell it differently.",
	"Kali": "Even a whisper can carry it onward."
}

var yuga := "Satya"

func _age(a: Dictionary) -> int:
	var fraction: float = a.age / a.lifespan
	if fraction < 0.15:
		return 0
	if fraction < 0.3:
		return 1
	return 2 if fraction < 0.75 else 3

func stage(a: Dictionary) -> String:
	return STAGES[_age(a)]

func story(a: Dictionary) -> String:
	var source := "" if a.teller.is_empty() else "From %s in %s. " % [a.teller, a.heard_in]
	return source + TALES[a.tale][_age(a)] + " " + CODA[yuga]

func _era(elapsed: float) -> String:
	var second := floori(elapsed) % 400
	if second < 160:
		return "Satya"
	if second < 280:
		return "Treta"
	return "Dvapara" if second < 360 else "Kali"

func born(a: Dictionary) -> void:
	# The initial story is an imagined beginning. No past teacher is remembered.
	a.memory.clear()
	a.tale = (a.id + a.life - 1) % TALES.size()
	a.teacher_key = ""
	a.teller = ""
	a.heard_in = ""

func setup(world) -> void:
	yuga = _era(world.elapsed)
	for a in world.agents:
		born(a)
		a.age = 0.0 if a.id < 5 else a.lifespan * ((a.id * 37) % 95) / 100.0
		if _age(a) >= 2:
			a.heard_in = yuga

func tick(world) -> void:
	yuga = _era(world.elapsed)
	# Learn once per life. Resolve contacts together so a story can travel
	# only one hop per tick, independent of the order of the agents.
	var encounters := []
	for a in world.agents:
		if a.age < 1.0 or not a.heard_in.is_empty():
			continue
		var nearby := 36.0
		var teacher := {}
		for b in world.agents:
			if b.age <= a.age or b.heard_in.is_empty():
				continue
			var d: float = a.pos.distance_squared_to(b.pos)
			if d < nearby or (d == nearby and (teacher.is_empty() or b.id < teacher.id)):
				teacher = b
				nearby = d
		if not teacher.is_empty() or _age(a) >= 2:
			encounters.append([a, teacher])
	for pair in encounters:
		var listener: Dictionary = pair[0]
		var teacher: Dictionary = pair[1]
		listener.heard_in = yuga
		if teacher.is_empty():
			world._remember(listener, "I imagined the beginning through %s." % TITLES[listener.tale])
		else:
			listener.teacher_key = "%d:%d"%[teacher.id,teacher.life]
			listener.teller = teacher.name
			listener.tale = teacher.tale
			world._remember(listener, "%s told me of %s." % [teacher.name, TITLES[listener.tale]])

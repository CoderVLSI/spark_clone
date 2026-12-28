extends RefCounted
## Home-only interventions. A boon returns the same person at the instant
## of death, before rebirth can assign a new child to the population slot.
var enabled := false
var anonymous := false
var vows := {}
var lotuses := []
var returns := 0
var offerings := 0

func _witness(w,a:Dictionary,event:String,detail:String) -> void:
	w._remember(a,detail)
	if not anonymous and w.civilization.enabled: w.civilization.witness(w,a,event)

func intervene(w,a:Dictionary,event:String) -> String:
	if not enabled or w.trial.enabled: return "Interventions are unavailable here."
	if event=="veil":
		anonymous = not anonymous
		return "You appear as a traveller." if anonymous else "You reveal yourself as the Source."
	if event=="manifest":
		if lotuses.size()>=8: return "Eight offerings are still waiting."
		var pos:Vector2 = w.avatar.pos if w.avatar.active else a.get("pos",Vector2.ZERO)
		lotuses.append({"pos":pos,"fruit":4})
		for person in w.agents:
			if person.pos.distance_to(pos)<=6.:
				_witness(w,person,event,"I saw a lotus of fruit appear.")
		return "A lotus holds four fruit for hungry passers-by."
	if a.is_empty(): return "Move within four metres of a resident."
	var who := "A traveller" if anonymous else "The Source"
	match event:
		"heal":
			a.hp = 1.
			a.hunger = 0.
			a.war_wound = false
			_witness(w,a,event,who+" restored my health.")
			return "%s is healed."%a.name
		"teach":
			var thought:String = w.minds.contemplate(a)
			if thought.is_empty(): return "Let the sleeper wake first."
			_witness(w,a,event,who+" asked me to look within.")
			return "%s asks, “%s”"%[a.name,thought]
		"resurrect":
			if vows.get(a.id)==a.life: return "This life is already protected."
			vows[a.id] = a.life
			return "%s will rise once at the shrine upon death."%a.name
		"reveal":
			for i in w.trees.size():
				if i not in a.known: a.known.append(i)
			_witness(w,a,event,who+" showed me every fruit tree on the island.")
			return "%s now knows all %d fruit trees."%[a.name,w.trees.size()]
	return ""

func raise_if_blessed(w,a:Dictionary,cause:String) -> bool:
	if not enabled or w.trial.enabled or vows.get(a.id)!=a.life: return false
	vows.erase(a.id)
	returns += 1
	a.pos = w.avatar.SPAWN
	a.hp = 1.
	a.hunger = 0.
	a.war_wound = false
	if a.age>=a.lifespan: a.lifespan = a.age+60.
	a.action = "rest"
	a.target = a.pos
	a.until = 0.
	a.next = 0.
	a.hot = false
	a.inside = false
	a.migration_target = null
	a.destination = -1
	_witness(w,a,"resurrect","I died of %s and returned at the shrine."%cause)
	w._log("%s returned to life at the shrine."%a.name)
	return true

func tick(w) -> void:
	for i in range(lotuses.size()-1,-1,-1):
		var lotus:Dictionary = lotuses[i]
		var hungry := {}
		for a in w.agents:
			if a.hunger>=.50 and a.pos.distance_squared_to(lotus.pos)<=25. and a.hunger>hungry.get("hunger",0.):
				hungry = a
		if hungry.is_empty(): continue
		hungry.hunger -= .50
		w._remember(hungry,"I ate fruit from a lotus.")
		offerings += 1
		lotus.fruit -= 1
		if lotus.fruit<=0: lotuses.remove_at(i)

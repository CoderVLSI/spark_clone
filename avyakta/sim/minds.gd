extends RefCounted
## A behavioral model with a one-second learning clock and a separate action gate.
## Slots hold only serializable values. No links to the world or the life archive.
const ARMS := ["Acquired ego", "Self-inquiry", "Ordinary", "Associative"]
const ASPECTS := ["body","possessions","bonds","standing","survival"]
const QUESTIONS := [
	"If my body changes, what do I mean by I?",
	"Before I picked the fruit, whose was it?",
	"Can I care for a friend without owning their choices?",
	"Who am I when nobody remembers my name?",
	"When fear appears, what notices it?"
]
var enabled := false
var arm := 2
var lives := {}
var reflections := 0
var predictions := 0
var error_sum := 0.
var baseline_sum := 0.
var dreams := 0
var awakenings := 0

func setup(w) -> void:
	lives.clear()
	reflections = 0
	predictions = 0
	error_sum = 0.
	baseline_sum = 0.
	dreams = 0
	awakenings = 0
	for a in w.agents:
		lives[a.id] = _fresh(a)

func _fresh(a:Dictionary) -> Dictionary:
	var initial := .22 if arm==2 else 0.
	return {"life":a.life, "weights":[initial,initial,initial,initial,initial], "fear":0.,
		"state":"Waking", "dream":"", "reflection":"", "count":0,
		"tendencies":{"caution":0.,"kindness":0.,"skill":0.},
		"previous_hp":a.hp, "previous_food":a.food, "previous_karma":a.karma,
		"previous_hunger":a.hunger, "predicted":null, "rates":{}, "episode":"",
		"sleep_start":null, "wake_change":null, "practice":0}

func rebirth(_w,a:Dictionary,child:Dictionary) -> void:
	var old:Dictionary = lives[a.id]
	var m := _fresh(child)
	# Transfer decayed inclinations, never a location, relationship, story or words.
	m.tendencies.caution = minf(1.,old.tendencies.caution*.63+(1.-clampf(a.hp,0.,1.))*.30)
	m.tendencies.kindness = old.tendencies.kindness*.65
	m.tendencies.skill = old.tendencies.skill*.65
	lives[child.id] = m

func _reflect(m:Dictionary) -> String:
	var strongest:int = m.weights.find(m.weights.max())
	m.reflection = QUESTIONS[strongest]
	m.count += 1
	reflections += 1
	m.weights[strongest] *= .38
	m.fear *= .71
	return m.reflection

func contemplate(a:Dictionary) -> String:
	if arm==3 or not enabled or not lives.has(a.id): return ""
	var m:Dictionary = lives[a.id]
	if m.state=="Deep sleep": return ""
	m.practice = 30
	return _reflect(m)

func _cycle(w,a:Dictionary,m:Dictionary) -> void:
	# Asynchronous sleep windows keep some of the community on watch.
	var phase:int = (roundi(w.elapsed)+a.id*17)%60
	var state := "Waking"
	if phase>=48 and a.hunger<.68 and a.hp>.45 and a.action not in ["flee","migrate"] and not a.inside and not a.hot:
		state = "Dream" if phase<54 else "Deep sleep"
	if m.state==state: return
	if m.state=="Waking":
		m.sleep_start = a.hunger
	if state=="Dream":
		dreams += 1
		var motif:String = "a grove by the shore"
		if arm!=3:
			motif = ["a seed that contains the entire forest","a clay cup becoming a mountain","a lotus floating on a shoreless sea"][a.tale]
		if m.episode=="danger":
			m.dream = "I escaped a wave of fire by climbing into "+motif+"."
		elif m.episode=="gift":
			m.dream = "I offered a fruit to a stranger and received "+motif+"."
		else:
			m.dream = "I walked through %s and found %s."%[w.society.regions[a.region].name,motif]
	elif state=="Waking":
		_wake(a,m)
	m.state = state

func _wake(a:Dictionary,m:Dictionary) -> void:
	if m.sleep_start!=null:
		awakenings += 1
		m.wake_change = a.hunger-m.sleep_start
		m.sleep_start = null
	m.state = "Waking"
	a.next = 0.

func _forecast(a:Dictionary,m:Dictionary) -> void:
	# Online one-step prediction. Use only this resident's observed changes.
	if m.predicted!=null:
		predictions += 1
		error_sum += absf(a.hunger-m.predicted)
		baseline_sum += absf(a.hunger-m.previous_hunger)
		var change:float = a.hunger-m.previous_hunger
		m.rates[m.predictor] = lerpf(m.rates.get(m.predictor,0.),change,.23)
	m.predictor = "%s/%d/%d"%[a.action,int(a.food>0),int(a.hunger>.45)]
	m.previous_hunger = a.hunger
	m.predicted = clampf(a.hunger+m.rates.get(m.predictor,0.),0.,1.)

func tick(w) -> void:
	for a in w.agents:
		var m:Dictionary = lives[a.id]
		if m.life!=a.life:
			m = _fresh(a)
			lives[a.id] = m
		_cycle(w,a,m)
		var surprise := absf(m.predicted-a.hunger) if m.predicted!=null else 0.
		_forecast(a,m)
		var pain := clampf(m.previous_hp-a.hp,0.,1.)
		var alarm := maxf(pain,float(a.action=="flee" or a.hot or a.inside))
		var gain := float(a.food>m.previous_food)
		var gave := float(a.karma>m.previous_karma)
		var close := clampf(a.bonds.size()/6.,0.,1.)
		var need := maxf(0.,(a.hunger-.55)*2.)
		var t:Dictionary = m.tendencies
		t.caution = minf(1.,t.caution*.994+.15*alarm)
		t.kindness = minf(1.,t.kindness*.997+.19*gave)
		t.skill = minf(1.,t.skill*.998+.12*gain)
		if alarm>0.: m.episode = "danger"
		elif gave>0.: m.episode = "gift"
		m.previous_hp = a.hp
		m.previous_food = a.food
		m.previous_karma = a.karma
		var sampled := [pain+need*.18, gain*.6+a.food*.065, close*.18, gave+.03*minf(a.karma,4), alarm+need*.4]
		# The associative control learns salience from bodily changes, without
		# an attachment prior, supplied questions or a spiritual interpretation.
		var feedback:float = clampf(.05+pain+surprise+gain+gave,0.,1.) if arm==3 else 1.
		for i in 5:
			m.weights[i] = clampf(m.weights[i]*.994+sampled[i]*.083*feedback,0.,1.)
		m.fear = clampf(m.fear*.79+alarm*(.16+.31*m.weights[4])+t.caution*.045+need*.085,0.,1.)
		var now := roundi(w.elapsed)
		var practice:bool = m.practice>0 or (arm==2 and a.id%7==0 and a.age>20.)
		m.practice = maxi(0,m.practice-1)
		if m.state=="Waking" and m.weights.max()>.025 and (arm==1 or (practice and (now+a.id)%6==0)):
			_reflect(m)

func act(w,a:Dictionary) -> bool:
	var m:Dictionary = lives[a.id]
	if m.state!="Waking":
		if a.inside or a.hot or (w.geology.enabled and w.geology.damage_rate(a.pos)>0.) or a.hunger>=.68 or a.hp<=.45 or a.action=="flee" or a.destination>=0:
			_wake(a,m)
		else:
			a.action = "rest"
			a.next = 0.
			return true
	if w.elapsed<a.next or w.elapsed<a.until or a.destination>=0 or a.hunger>=.9:
		return false
	var p:Vector2 = a.pos
	var t:Dictionary = m.tendencies
	# Caution expands avoidance. Ordinary emergency behavior stays available.
	var pool:Vector2 = w._nearest_pool(p)
	if p.distance_to(pool)<4.7+2.*m.fear+t.caution and (m.fear>.10 or t.caution>.10):
		a.action = "flee"
		a.target = (p+pool.direction_to(p)*8.).limit_length(47.)
		a.next = w.elapsed+.5
		w._move(a)
		return true
	if a.inside or a.hot or (w.geology.enabled and w.geology.damage_rate(p)>0.) or p.distance_to(w._nearest_fire(p))<4.5: return false
	# Skilled gatherers notice additional nearby sites. Past coordinates never transfer.
	if t.skill>.1:
		for i in w.trees.size():
			if p.distance_to(w.trees[i])<10.+6.*a.genes.perception+4.*t.skill and i not in a.known:
				a.known.append(i)
	if a.food<=0 or a.hunger>.44 or not w.allow_sharing: return false
	var reluctance:float = .52*m.weights[1]+.28*m.weights[0]+.35*m.fear
	var care:float = a.generosity+.40*t.kindness+.22*m.weights[2]+.12*m.weights[3]
	if reluctance>care:
		a.action = "rest"
		a.next = w.elapsed+.45
		return true
	if care-reluctance>.79:
		var id:int = w._recipient(a)
		if id>=0:
			a.action = "share"
			a.recipient = id
			a.next = w.elapsed+.7
	return false

func attachment(m:Dictionary) -> float:
	var total := 0.
	for weight in m.weights: total += weight
	return total/5.

func observation(a:Dictionary) -> Dictionary:
	if not enabled or not lives.has(a.id): return {}
	var m:Dictionary = lives[a.id]
	return {"state":m.state,"dream":m.dream,"reflection":m.reflection,
		"attachment":snappedf(attachment(m),.001),"fear":snappedf(m.fear,.001),
		"next_hunger":m.predicted,"tendencies":m.tendencies.duplicate(),
		"strongest":ASPECTS[m.weights.find(m.weights.max())] if m.weights.max()>0 else "",
		"hunger_change_after_sleep":m.wake_change}

func describe(a:Dictionary) -> String:
	var d := observation(a)
	if d.is_empty(): return ""
	var t:Dictionary = d.tendencies
	var thought:String = d.reflection if d.reflection else "No inquiry yet"
	return "%s   ·   Attachment %.0f%%   ·   Fear %.0f%%\nCaution %.0f%%   ·   Care %.0f%%   ·   Skill %.0f%%\n%s\n%s"%[d.state,d.attachment*100.,d.fear*100.,
		t.caution*100.,t.kindness*100.,t.skill*100.,thought,d.dream if d.dream else "No dream recalled"]

func metrics(w) -> Dictionary:
	var mean_attachment := 0.
	var mean_fear := 0.
	var asleep := 0
	for m in lives.values():
		mean_attachment += attachment(m)
		mean_fear += m.fear
		asleep += int(m.state!="Waking")
	return {"arm":arm,"second":roundi(w.elapsed),"attachment":mean_attachment/lives.size(),
		"fear":mean_fear/lives.size(),"asleep":asleep,"shares":w.shares,"reflections":reflections,
		"rebirths":w.rebirths,"dreams":dreams,"awakenings":awakenings,"predictions":predictions,
		"hunger_mae":error_sum/predictions if predictions else null,
		"persistence_mae":baseline_sum/predictions if predictions else null}

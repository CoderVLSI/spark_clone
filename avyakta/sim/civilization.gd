extends RefCounted
## A bounded island economy and cultural transmission model. Interpretations
## are authored hypotheses. The prevalence of each varies with experience.
const TOPICS := ["origins","death","dreams","avatar"]
const IDEAS := [
	["All forms grew from one hidden seed.", "The first hands shaped the world from clay.", "I think the world began on the waters of Narayana."],
	["What we do plants the seed of another life.", "Our bodies return to earth. What else survives?", "I think we return like waves to one sea."],
	["Dreams show seeds of what is yet to come.", "My mind shapes dreams from the day’s fragments.", "In dreams we may touch the first sea."],
	["The visitor may be an ancestor returned.", "I think the visitor is a skilled traveller.", "Perhaps the One visits us in human form."]
]
const SCHOOLS := ["Seed","Clay","Sea"]
const COST := {"houses":120, "farms":140, "roads":165, "temples":180}
const EVENTS := {"heal": [3,1], "teach":[2,1], "resurrect":[1,0], "manifest":[3,2], "reveal":[0,2]}
const JUNCTION := Vector2(0,4)
var enabled := false
var towns := []
var views := []
var roads := []
var changes := 0
var exchanges := 0
var revision := 0

func setup(w) -> void:
	enabled = false
	changes = 0
	exchanges = 0
	revision = 0
	roads.clear()
	views.clear()
	towns.clear()
	for r in w.society.regions:
		towns.append({"houses":0,"farms":0,"temples":0,"roads":0,"work":0,"project":"",
			"city":false,"ruler":"","title":"","grain":0,"crop":0,"school":-1,
			"petition":0,"local_deaths":0,"harvests":0,"votes":[0,0,0]})
	for a in w.agents:
		views.append(_new(a))

func _new(a:Dictionary) -> Dictionary:
	return {"life":a.life,"idea":[a.tale,-1,-1,-1],"weight":[2,0,0,0],
		"tale":a.tale,"source":"My first tale","region":a.region,"position":a.pos,"dream":"","last":0}

func _view(a:Dictionary) -> Dictionary:
	if views[a.id].life!=a.life:
		views[a.id] = _new(a)
	return views[a.id]

# An opposing explanation first weakens a conviction. Testimony is weaker
# than a first-hand experience and cannot produce limitless certainty.
func _consider(v:Dictionary, topic:int, idea:int, strength:int, source:String) -> void:
	var current:int = v.idea[topic]
	var weight:int = v.weight[topic]
	if current==idea:
		v.weight[topic] = mini(7,weight+strength)
		return
	if current!=-1 and weight>strength:
		v.weight[topic] -= strength
		return
	if current!=-1: changes+=1
	v.idea[topic] = idea
	v.weight[topic] = maxi(1,strength-weight)
	v.last = topic
	v.source = source

func witness(w,a:Dictionary,event:String) -> void:
	if not enabled or w.trial.enabled or not EVENTS.has(event) or a.is_empty(): return
	if views[a.id].life!=a.life: _observe(w,a)
	var v := _view(a)
	var lens:int = v.idea[0]
	var topic:int = EVENTS[event][0]
	var idea:int = EVENTS[event][1]
	# An observer's prior story colours how they interpret the very same act.
	if topic!=3: _consider(v,topic,idea,4,"The visitor")
	_consider(v,3,lens if a.boldness<.65 else idea,5,"The visitor")
	towns[a.region].petition+=3

func _observe(w,a:Dictionary) -> void:
	var v:Dictionary = views[a.id]
	if v.life!=a.life:
		var region:int = v.region
		towns[region].petition+=2
		towns[region].local_deaths+=1
		var lost := "%d:%d"%[a.id,v.life]
		for other in w.agents:
			if other.id==a.id or other.life!=views[other.id].life: continue
			if lost in other.parents or lost in other.children or (other.region==region and other.pos.distance_to(v.position)<7.):
				var friend:Dictionary = views[other.id]
				_consider(friend,1,friend.idea[0],3,"Loss in the community")
		v = _view(a)
	v.region = a.region
	v.position = a.pos
	if v.tale!=a.tale:
		v.tale = a.tale
		_consider(v,0,a.tale,4,a.teller if a.teller else "A new account")
	# Competing explanations also enter through direct experience. Floods,
	# sowing and work on dwellings can challenge even a dominant school.
	if w.flooding and w._danger(a.pos)<8. and int(w.elapsed)%4==0:
		_consider(v,0,2,4,"Watching the flood")
	elif a.action in ["plant","harvest"]:
		_consider(v,0,0,4,"Watching grain grow")
	elif a.action=="rest" and towns[a.region].houses and a.pos.distance_to(w.society.regions[a.region].center)<12.:
		_consider(v,0,1,3,"Resting in a clay house")
	if w.minds.enabled:
		var dream:String = w.minds.lives[a.id].dream
		if dream and dream!=v.dream:
			v.dream = dream
			_consider(v,2,a.tale if a.boldness>.45 else v.idea[0],5,"A dream")
			towns[a.region].petition+=1
	if w.disasters.kind and w.disasters.age>=0. and w.disasters.age<1. and a.pos.distance_to(w.disasters.center)<w.disasters.radius:
		towns[a.region].petition+=1

func _exchange(w) -> void:
	# Collect all pairs first so one conversation cannot cascade across
	# the island during a single second. Every fourth listener participates.
	var rows := []
	var now := floori(w.elapsed)
	for a in w.agents:
		if (a.id+now)%4!=0 or (w.minds.enabled and w.minds.lives[a.id].state!="Waking"): continue
		var best := -1
		var score := -INF
		var topic := 0
		for b in w.agents:
			if b.id==a.id: continue
			var distance:float = a.pos.distance_squared_to(b.pos)
			if distance>36. or (w.minds.enabled and w.minds.lives[b.id].state!="Waking"): continue
			var v:Dictionary = views[b.id]
			var t := posmod(floori(now/4.)+a.id+b.id,4)
			if v.idea[t]<0: continue
			var rank:float = v.weight[t]+a.bonds.get(w.lineage._key(b),0)*.025-distance*.08
			if rank>score:
				best = b.id
				score = rank
				topic = t
		if best>=0: rows.append([a.id,best,topic,views[best].idea[topic]])
	for row in rows:
		var listener:Dictionary = views[row[0]]
		var teacher:Dictionary = w.agents[row[1]]
		var town:Dictionary = towns[teacher.region]
		var strength := 2 if town.temples and row[3]==town.school else 1
		var prior:int = listener.idea[row[2]]
		_consider(listener,row[2],row[3],strength,teacher.name)
		exchanges+=1
		if prior!=listener.idea[row[2]]:
			towns[listener.region].petition+=1
			if prior>=0:
				w._remember(w.agents[row[0]],"%s changed my view of %s."%[teacher.name,TOPICS[row[2]]])

func route(center:Vector2) -> Array:
	# The northern villages skirt the central shrine on opposite sides.
	var mid := Vector2(signf(center.x)*12.,1.) if center.y<0. else Vector2(signf(center.x)*9.,15.)
	return [[center,mid],[mid,JUNCTION]]

func road_factor(p:Vector2) -> float:
	if not enabled: return 1.
	for segment in roads:
		if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,segment[0],segment[1]))<=1.21:
			return 1.24
	return 1.

func _choose(r:Dictionary,t:Dictionary) -> String:
	# Food pressure, residents without shelter, commerce and requests
	# for a shared meeting place compete for the same available labour.
	var bids := {}
	if t.houses<3 and r.population>4+t.houses*8:
		bids.houses = r.population-t.houses*8
	if t.farms<2 and "Sowing" in r.discoveries and (r.need or r.drought or r.population>t.farms*20+6):
		bids.farms = 5+2*r.need+(12 if r.drought else 0)-t.farms*3
	if t.roads==0 and r.established and (r.need or r.population>8):
		bids.roads = 8+r.pressure
	if t.temples==0 and t.petition>=6 and t.school>=0:
		bids.temples = mini(26,t.petition)
	var best := ""
	for project in bids:
		if best=="" or bids[project]>bids[best]: best = project
	return best

func _govern(w,i:int,members:Array) -> void:
	var t:Dictionary = towns[i]
	var r:Dictionary = w.society.regions[i]
	if not t.city and r.population>=12 and r.country and t.houses>=1 and t.farms and t.temples and t.roads:
		t.city = true
		t.title = r.name+" Kingdom" if r.enemy>=0 or r.pressure>3 or t.votes[t.school]*4>r.population*3 else r.name+" Council"
		r.country = t.title
		w._log("%s became a city and founded the %s."%[r.name,t.title])
		revision+=1
	if not t.city: return
	var successor := {}
	var best := -INF
	var prior:Dictionary = w.lineage.records.get(t.ruler,{})
	for a in members:
		if t.ruler==w.lineage._key(a): return
		if w.tradition.stage(a)=="Child": continue
		var merit:float = a.karma + a.generosity + a.bonds.size()*.2
		if t.title.ends_with("Kingdom") and w.lineage._key(a) in prior.get("children",[]): merit+=1000.
		if merit>best:
			successor = a
			best = merit
	if not successor.is_empty():
		t.ruler = w.lineage._key(successor)
		w._remember(successor,"I was chosen to lead the %s."%t.title)
		w._log("%s now leads the %s."%[successor.name,t.title])

func _build(w,i:int,members:Array) -> void:
	var r:Dictionary = w.society.regions[i]
	var t:Dictionary = towns[i]
	if members.is_empty(): return
	t.votes = [0,0,0]
	var workers := []
	var hungry := {}
	for a in members:
		t.votes[views[a.id].idea[0]]+=1
		if a.hunger>.52 and a.food==0 and (hungry.is_empty() or hungry.hunger<a.hunger): hungry=a
		if w.minds.enabled and w.minds.lives[a.id].state!="Waking": continue
		if a.hunger<.75 and a.hp>.55 and a.action not in ["flee","migrate"] and w.tradition.stage(a)!="Child":
			workers.append(a)
	t.school = t.votes.find(t.votes.max())
	if t.farms and not r.burning:
		t.crop+=t.farms*(1 if r.drought else 3)
		if t.crop>=48:
			t.crop-=48
			t.grain = mini(8,t.grain+2)
			t.harvests+=1
	if t.grain and not hungry.is_empty():
		t.grain-=1
		hungry.food+=1
		w._remember(hungry,"The village granary fed me.")
	if t.houses:
		var beds:int = t.houses*8
		for a in members:
			if a.hp<1. and a.pos.distance_to(r.center)<12. and a.action!="flee" and beds>0:
				beds-=1
				a.hp = minf(1.,a.hp+.018)
	if workers.is_empty() or not r.established: return
	if not t.project: t.project = _choose(r,t)
	if t.project:
		t.work+=mini(12,workers.size())
		if t.work>=COST[t.project]:
			var kind:String = t.project
			t[kind]+=1
			if kind=="roads": roads.append_array(route(r.center))
			var builder:Dictionary = workers[floori(w.elapsed)%workers.size()]
			var label:String = {"houses":"houses","farms":"a farm","temples":"a temple","roads":"a road"}[kind]
			if kind=="houses": _consider(views[builder.id],0,1,5,"Shaping clay walls")
			w._remember(builder,"I helped build %s in %s."%[label,r.name])
			w._log("%s and neighbours built %s in %s."%[builder.name,label,r.name])
			t.work = 0
			t.project = ""
			revision+=1
	_govern(w,i,members)

func tick(w) -> void:
	if not enabled or w.trial.enabled: return
	var groups := [[],[],[],[]]
	for a in w.agents:
		_observe(w,a)
		groups[a.region].append(a)
	_exchange(w)
	for i in towns.size(): _build(w,i,groups[i])

func _read(a:Dictionary) -> Dictionary:
	# Inspection between a rebirth and the next social tick must not erase
	# the pending loss or give the new resident their predecessor’s views.
	return views[a.id] if views[a.id].life==a.life else _new(a)

func observation(a:Dictionary) -> Dictionary:
	if not enabled: return {}
	var v := _read(a)
	var t:Dictionary = towns[a.region]
	var out := {"settlement":t.title,"source":v.source}
	for topic in 4:
		var idea:int = v.idea[topic]
		out[TOPICS[topic]] = IDEAS[topic][idea] if idea>=0 else "I have yet to form a view about %s."%TOPICS[topic]
	out.belief = out[TOPICS[v.last]]
	return out

func describe(a:Dictionary) -> String:
	if not enabled: return ""
	var v := _read(a)
	return "%s tradition   ·   %s   ·   %s\n%s"%[SCHOOLS[v.idea[0]],TOPICS[v.last].capitalize(),v.source,observation(a).belief]

func summary(w) -> Array:
	var lines := []
	for i in towns.size():
		var t:Dictionary = towns[i]
		var r:Dictionary = w.society.regions[i]
		var school:String = SCHOOLS[t.school] if t.school>=0 else "Open"
		var title:String = t.title if t.city else r.name
		if t.city and w.lineage.records.has(t.ruler): title+=" · "+w.lineage.records[t.ruler].name
		lines.append("%s / Homes %d   Farms %d   Roads %d   Temples %d · %s"%[title,t.houses,t.farms,t.roads,t.temples,school])
	return lines

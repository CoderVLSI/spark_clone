extends RefCounted
## Home-player actions at the four waystations. The caller handles proximity
## to a regional lamp and pause. Station numbers are one-based chart indices.
const MIN_NEED := .35
const MEAL := .5

func _allowed(w) -> bool:
	return w.avatar.active and not w.trial.enabled and w.avatar.journey.has("travel")

func _name(w,station:int) -> String:
	return w.society.regions[station-1].name

func _tree(w,station:int) -> int:
	var best := -1
	var fullest := 1 # Keep the last fruit on every tree.
	for i in w.trees.size():
		if w.fruit[i]>fullest and w.society._nearest(w.trees[i])==station-1:
			best = i
			fullest = w.fruit[i]
	return best

func _recipient(w,station:int) -> Dictionary:
	var hungry := {}
	for a in w.agents:
		if a.region!=station-1 or a.food>0 or a.hunger<MIN_NEED: continue
		if hungry.is_empty() or a.hunger>hungry.hunger: hungry = a
	return hungry

# Rotate through the other three regions, skipping those without current need.
func _target(w,source:int,count:int) -> int:
	for i in 3:
		var station := 1+(source+(count+i)%3)%4
		if not _recipient(w,station).is_empty(): return station
	return -1

func hint(w,station:=-1) -> String:
	if not _allowed(w): return ""
	var travel:Dictionary = w.avatar.journey.travel
	var parcel:Dictionary = travel.get("parcel",{})
	if not parcel.is_empty():
		return "Deliver to "+_name(w,parcel.target)
	if station<1 or station>4: return ""
	if _tree(w,station)<0: return "No surplus here"
	var target := _target(w,station,travel.get("deliveries",0))
	return "Pack fruit for "+_name(w,target) if target>0 else "No requests yet"

func contract(w,station:int) -> String:
	if not _allowed(w) or station<1 or station>4: return ""
	var travel:Dictionary = w.avatar.journey.travel
	var parcel:Dictionary = travel.get("parcel",{})
	var completed:int = travel.get("deliveries",0)
	if parcel.is_empty():
		var tree := _tree(w,station)
		if tree<0: return "No spare fruit in %s. Try another station."%_name(w,station)
		var target := _target(w,station,completed)
		if target<0: return "No other region needs fruit right now."
		w.fruit[tree] -= 1
		travel.parcel = {"source":station,"target":target}
		travel.pick = target
		return "Packed one fruit from %s. Deliver it to %s."%[_name(w,station),_name(w,target)]
	if parcel.target!=station:
		travel.pick = parcel.target
		return "Your fruit is for %s."%_name(w,parcel.target)
	# Recheck the actual living population. A named recipient might have
	# moved, eaten or been reborn while the player was travelling.
	var recipient := _recipient(w,station)
	if recipient.is_empty():
		var next := _target(w,parcel.source,completed)
		if next<0: return "No requests now. Keep this fruit and check here later."
		parcel.target = next
		travel.pick = next
		return "Local needs are met. Take this fruit to %s instead."%_name(w,next)
	var source := _name(w,parcel.source)
	recipient.hunger = maxf(0.,recipient.hunger-MEAL)
	travel.parcel = {}
	travel.deliveries = completed+1
	w._remember(recipient,"The Source brought me fruit from %s."%source)
	w._log("%s received fruit from %s at %s."%[recipient.name,source,_name(w,station)])
	return "Fed %s in %s. Deliveries completed   %d"%[recipient.name,_name(w,station),travel.deliveries]

func _title(w,entry:String) -> String:
	# Journal entries retain the original text even if the teller has since
	# learned a different tradition, moved away or started another life.
	for i in w.tradition.TALES.size():
		for version in w.tradition.TALES[i]:
			if version in entry: return w.tradition.TITLES[i]
	return "the beginning"

func share(w) -> String:
	if not _allowed(w): return ""
	var travel:Dictionary = w.avatar.journey.travel
	var stories:Dictionary = travel.get("stories",{})
	if stories.is_empty(): return "Collect a creation story at a regional lamp first."
	var listener:Dictionary = w.avatar.nearby(w)
	if listener.is_empty(): return "Stand within 4 m of an island resident."
	# At most one record per resident slot and four entries per life. Stories
	# retold by the player do not replace the resident's original teacher.
	var history:Dictionary = travel.get("listeners",{})
	var record:Dictionary = history.get(listener.id,{})
	if record.get("life",0)!=listener.life:
		record = {"life":listener.life,"heard":[]}
	var station:int = travel.get("pick",0)
	if not stories.has(station):
		for i in range(1,5):
			if stories.has(i) and i not in record.heard:
				station = i
				break
	if not stories.has(station): return "%s has heard all your stories."%listener.name
	if station in record.heard:
		return "%s already heard the tale from %s."%[listener.name,_name(w,station)]
	var source := _name(w,station)
	var title := _title(w,stories[station])
	record.heard.append(station)
	history[listener.id] = record
	travel.listeners = history
	travel.retellings = travel.get("retellings",0)+1
	w._remember(listener,"The Source retold %s’s story of %s."%[source,title])
	return "%s heard %s’s tale of %s."%[listener.name,source,title]

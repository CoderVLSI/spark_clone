extends RefCounted
## Permanent features are keyed by the island's finite set of vents and springs.
## Repeated eruptions build a higher cone. Floods leave a dry former riverbed.
## Only the dedicated home simulation opts in. No ecology random draws are used.
const CELL := 6.
const FAULT_EDGE := 1.28
const CRACK := .54
const BANK := 2.15
const STREAM := .92
var enabled := false
var revision := 0
var cones := []
var rifts := []
var channels := []
var old_beds := []
var floods := 0
var departures := 0
var _wet := false
var _impact := -1
var _fault_grid := {}
var _water_grid := {}

func tick(w) -> void:
	if not enabled or w.trial.enabled: return
	var d = w.disasters
	if d.enabled and d.kind in ["volcano","earthquake"] and d.age>=0. and d.sequence!=_impact:
		_impact = d.sequence
		if d.kind=="volcano": _deposit(d.center)
		else: _fracture(d.center)
		revision += 1
	if w.flooding==_wet: return
	_wet = w.flooding
	revision += 1
	if not _wet: return
	floods += 1
	_divert(w)
	_relocate(w)

func _deposit(center:Vector2) -> void:
	for site in cones:
		if site.center==center:
			site.rise = minf(7.,site.rise+1.25)
			return
	cones.append({"center":center,"rise":4.5,"radius":minf(9.,47.-center.length())})

func _fracture(center:Vector2) -> void:
	for path in rifts:
		if path[path.size()>>1]==center: return
	var normal := center.normalized()
	var along := normal.orthogonal()
	var path := PackedVector2Array()
	for i in range(-7,8):
		var offset := 1.1*sin(i*2.63)+.54*sin(i*1.5)
		path.append((center+along*i*2.22+normal*offset).limit_length(45.))
	rifts.append(path)
	_index(path,_fault_grid,FAULT_EDGE)

func _divert(w) -> void:
	var n:int = w.hazards.size()
	var source := (floods-1)%n
	var start:Vector2 = w.hazards[source]
	var pass_no := floori((floods-1)/float(n))
	# A changed outlet and an alternating bend route water around mounds.
	var angle := start.angle()+.49*sin(pass_no*2.4+source*1.04)
	var outlet := Vector2.from_angle(angle)*47.
	var side := start.direction_to(outlet).orthogonal()
	var path := PackedVector2Array()
	for i in 17:
		var t := i/16.
		var p := start.lerp(outlet,t)+side*(sin(t*TAU+source)*sin(t*PI)*3.8*pow(-1.,pass_no))
		for site in cones:
			var rel:Vector2 = p-site.center
			var clearance:float = site.radius+1.
			if rel.length()<clearance:
				var shift := sqrt(maxf(0.,clearance*clearance-pow(rel.dot(side.orthogonal()),2.)))
				p += side*(shift*(1. if (start-site.center).dot(side)>=0. else -1.)-rel.dot(side))
		path.append(p.limit_length(47.))
	if source<channels.size():
		if source>=old_beds.size(): old_beds.append(channels[source])
		else: old_beds[source] = channels[source]
		channels[source] = path
	else:
		channels.append(path)
	_water_grid.clear()
	for route in channels: _index(route,_water_grid,BANK)
	w._log("Floodwater carved a new course from spring %d."%(source+1))

func _relocate(w) -> void:
	# Start journeys. Society registers actual arrivals, deadline and affiliation.
	var moved := 0
	for a in w.agents:
		if a.destination>=0 or a.war_wound: continue
		var home:Dictionary = w.society.regions[a.region]
		if _distance(a.pos,_water_grid)>5. and _distance(home.center,_water_grid)>4.: continue
		var target := -1
		var best := -INF
		for i in w.society.regions.size():
			if i==a.region: continue
			var camp:Dictionary = w.society.regions[i]
			if _distance(camp.center,_water_grid)<5. or _distance(camp.center,_fault_grid)<1.: continue
			var value:float = (12 if camp.established else 0)+camp.fruit*.3-camp.population*.2
			value -= a.pos.distance_to(camp.center)*.25+int(camp.burning)*12+int(camp.drought)*6
			if value>best:
				target = i
				best = value
		if target<0: continue
		a.destination = target
		a.migration_target = w.society.regions[target].center
		a.deadline = w.society._time+52
		w._remember(a,"I left %s when the river rose."%home.name)
		moved += 1
	departures += moved
	if moved>0: w._log("%d residents left the floodplain."%moved)

# A small spatial index avoids scanning every bend for every person. Include
# the evacuation strip, wider than the part of a channel carrying water.
func _index(path:PackedVector2Array,grid:Dictionary,width:float) -> void:
	var margin := Vector2.ONE*maxf(5.,width)
	for j in range(1,path.size()):
		var a := path[j-1]
		var b := path[j]
		var lo := ((a.min(b)-margin)/CELL).floor()
		var hi := ((a.max(b)+margin)/CELL).floor()
		for y in range(int(lo.y),int(hi.y)+1):
			for x in range(int(lo.x),int(hi.x)+1):
				var key := Vector2i(x,y)
				if not grid.has(key): grid[key] = []
				grid[key].append(a)
				grid[key].append(b)

func _distance(p:Vector2,grid:Dictionary) -> float:
	var key := Vector2i((p/CELL).floor())
	if not grid.has(key): return INF
	var lines:Array = grid[key]
	var best := INF
	for j in range(1,lines.size(),2):
		var q := Geometry2D.get_closest_point_to_segment(p,lines[j-1],lines[j])
		best = minf(best,p.distance_squared_to(q))
	return sqrt(best)

func rock_height(p:Vector2) -> float:
	var h := 0.
	for site in cones:
		var d:float = p.distance_squared_to(site.center)
		if d>=site.radius*site.radius: continue
		var t:float = sqrt(d)/site.radius
		# Lower caldera inside a rim, outer scree tapering to grass.
		var rise := .83+.17*smoothstep(0.,.22,t) if t<.22 else (1.-t)/.78
		h = maxf(h,rise*site.rise)
	return h

func height(p:Vector2) -> float:
	if not enabled: return 0.
	var edge := _distance(p,_fault_grid)
	var ridge := maxf(0.,1.-absf(edge-.64)/.64)*.32
	return rock_height(p)+ridge

func water_width() -> float:
	return BANK if _wet else STREAM

func speed_factor(p:Vector2) -> float:
	if not enabled: return 1.
	if _distance(p,_water_grid)<=water_width(): return .55 if _wet else .8
	if _distance(p,_fault_grid)<=FAULT_EDGE: return .7
	if rock_height(p)>.05: return .82
	return 1.

func hazard_name(p:Vector2) -> String:
	if not enabled: return ""
	if _wet and _distance(p,_water_grid)<=BANK: return "current"
	if _distance(p,_fault_grid)<=CRACK: return "rift"
	return ""

func damage_rate(p:Vector2) -> float:
	match hazard_name(p):
		"current": return .16
		"rift": return .11
	return 0.

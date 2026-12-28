extends RefCounted
## Home-island hazards. Timing uses the world's fixed ticks, including when
## fast-forwarding or restoring a save. No resident or wildlife RNG is drawn.
const CYCLE := ["earthquake","lightning","volcano"]
const WARNING := {"earthquake":4., "lightning":3., "volcano":6.}
const DURATION := {"earthquake":6., "lightning":3., "volcano":12.}
const RADII := {"earthquake":18., "lightning":12., "volcano":16.}
const ADVICE := {"earthquake":"Leave the shaking ground.", "lightning":"Move away from the marked tree.", "volcano":"Escape the lava field."}
const INTERVAL := 420
var enabled := false
var kind := ""
var center := Vector2.ZERO
var radius := 0.
var age := 0.
var duration := 0.
var next_tick := INTERVAL
var impact_tick := 0
var sequence := 0
var warned := {}

func trigger(w,event:String) -> bool:
	if not enabled or w.trial.enabled or kind!="" or event not in CYCLE or w.trees.is_empty():
		return false
	# Prefer an unburned tree outside the shrine's respawn area. Stable order
	# makes targets independent of camera motion and rendering frame rate.
	var start := posmod(w.research_seed+sequence*7,w.trees.size())
	var best := -INF
	for offset in w.trees.size():
		var p:Vector2 = w.trees[(start+offset)%w.trees.size()]
		var score := (4. if p.distance_to(w.avatar.SPAWN)>RADII[event]+3. else 0.)
		score += 2. if p not in w._burned else 0.
		score += 1. if p.length()<35 else 0.
		if score>best:
			best = score
			center = p
	kind = event
	radius = RADII[kind]
	duration = DURATION[kind]
	age = -WARNING[kind]
	impact_tick = w._ticks+roundi(-age/w.STEP)
	next_tick = w._ticks+INTERVAL
	sequence += 1
	warned.clear()
	w._log(message())
	return true

func message() -> String:
	if not enabled or kind=="": return ""
	var label := "Volcanic eruption" if kind=="volcano" else kind.capitalize()
	var status := "in %ds"%ceili(-age) if age<0. else "active"
	return "%s %s   ·   %s"%[label,status,ADVICE[kind]]

func advance(w) -> void:
	if not enabled or w.trial.enabled: return
	if kind=="":
		if w._ticks>=next_tick: trigger(w,CYCLE[sequence%3])
		return
	var ticks:int = w._ticks-impact_tick
	age = ticks*w.STEP
	if age>=duration:
		w._log("%s passed. Watch for remaining fires."%kind.capitalize())
		kind = ""
		radius = 0.
		duration = 0.
		age = 0.
		warned.clear()
	elif ticks==0:
		w._log(message())
		if not w.flooding and kind!="earthquake":
			for j in w.trees.size():
				var p:Vector2 = w.trees[j]
				if p!=center and (kind=="lightning" or p.distance_to(center)>radius): continue
				if p in w._burned: continue
				w._burned[p] = w._ticks
				w.fruit[j] = 0
				w.fires.append(p)

func damage_rate(p:Vector2) -> float:
	if not enabled or kind=="" or age<0. or age>=duration: return 0.
	var d := p.distance_to(center)
	if d>=radius: return 0.
	var rate := .42
	if kind=="lightning":
		# Three short strikes at 0, 1 and 2 s. Ignore the gaps between bolts.
		if roundi(age*10.)%10>=3: return 0.
		rate = 2.8
	elif kind=="volcano": rate = .9
	return rate*(1.-.72*d/radius)

func evacuate(w,a:Dictionary) -> bool:
	if not enabled or kind=="" or w.trial.enabled: return false
	var p:Vector2 = a.pos
	if p.distance_to(center)>radius+1.: return false
	if warned.get(a.id)!=a.life:
		warned[a.id] = a.life
		w._remember(a,"I fled the %s."%kind)
	# Choose an escape with room to run even when the shore blocks the
	# direct route. Replan frequently enough to turn around pools or fire.
	if a.action!="flee" or a.next<=w.elapsed or p.distance_to(a.target)<.5:
		var away := center.direction_to(p)
		if away.is_zero_approx(): away = p.direction_to(Vector2.ZERO)
		if away.is_zero_approx(): away = Vector2.RIGHT
		var best := -INF
		for i in 12:
			var candidate := (p+away.rotated(i*TAU/12.)*7.).limit_length(47.)
			var score := center.distance_to(candidate)
			if w._danger(candidate)<5.: score -= 7.
			if candidate.distance_to(w._nearest_fire(candidate))<3.5: score -= 8.
			if candidate.distance_to(w.SHRINE)<9.: score -= 4.
			if score>best:
				best = score
				a.target = candidate
		a.next = w.elapsed+.55
	a.action = "flee"
	a.until = 0.
	a.thought = ""
	a.recipient = -1
	return true

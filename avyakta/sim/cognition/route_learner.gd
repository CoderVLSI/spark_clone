extends RefCounted
## A policy instance belongs to one observer life. It receives no world pointer,
## risk schedule, death label, clock, or feedback from hypothetical journeys.
const RECENT := 4
const POLICIES := ["unexposed","association","inquiry"]
var policy: String
var signals := {}

func _init(name: String) -> void:
	assert(name in POLICIES)
	policy = name
	for route in ["A","B"]:
		for signal_name in ["loss","keep"]:
			signals[route+signal_name] = {"n":0,"yes":0,"recent":[],"odds":0.}

func _all(s: Dictionary) -> float:
	return (1.+s.yes)/(2.+s.n)

func _recent(s: Dictionary) -> float:
	return (1.+s.recent.count(true))/(2.+s.recent.size())

func _update(key: String, outcome: bool) -> void:
	var s: Dictionary = signals[key]
	if policy == "inquiry":
		# Score both forecasts BEFORE incorporating evidence from this round.
		var wide := _all(s)
		var short := _recent(s)
		var likelihood := short/wide if outcome else (1.-short)/(1.-wide)
		s.odds = .75*s.odds + log(likelihood)
		s.recent.append(outcome)
		if s.recent.size()>RECENT: s.recent.pop_front()
	s.n += 1
	s.yes += int(outcome)

func observe(route: String, delivered: bool, same_carrier: bool) -> void:
	if policy=="unexposed": return
	_update(route+"loss",not delivered)
	_update(route+"keep",same_carrier)

func weight(key: String) -> float:
	if policy!="inquiry": return 0.
	return 1./(1.+exp(-signals[key].odds))

func estimate(key: String) -> float:
	var s: Dictionary = signals[key]
	return lerpf(_all(s),_recent(s),weight(key))

func choose(rich: String, handoff := false) -> String:
	var a := (3 if rich=="A" else 2)*(1.-estimate("Aloss"))
	var b := (3 if rich=="B" else 2)*(1.-estimate("Bloss"))
	if not handoff:
		a += 2.*estimate("Akeep")
		b += 2.*estimate("Bkeep")
	if is_equal_approx(a,b): return rich
	return "A" if a>b else "B"

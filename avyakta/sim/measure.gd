extends RefCounted
## Called at the end of an exact simulated second, after all births and events.
const COLUMNS := ["second","mean_hunger","starving_fraction","rebirths","shares","hunts","harvests","migrations","tales","wars","recalled_births","age","hunger","fire","flood","war","deer","immature","known_sites"]
const RUN := ["seed","recall","sharing","seconds","agents","rebirths","age","hunger","fire","flood","war","shares","recalled_births","mean_hunger","starving_fraction","migrations","wars","harvests","hunts","tales"]

static func sample(w) -> Dictionary:
	var hunger := 0.
	var starving := 0
	var stories := 0
	var young := 0
	var sites := 0
	for a in w.agents:
		hunger += a.hunger
		starving += int(a.hunger >= .92)
		young += int(a.age < a.lifespan*.30)
		stories += int(not a.teller.is_empty())
		sites += a.known.size()
	var count := float(w.agents.size())
	var row := {"second":roundi(w.elapsed),"mean_hunger":hunger/count,"starving_fraction":starving/count,
		"rebirths":w.rebirths,"shares":w.shares,"hunts":w.ecology.hunts,"harvests":w.ecology.harvests,
		"migrations":w.society.migrations,"wars":w.society.wars,"tales":stories,
		"recalled_births":w.recalled_births,"deer":w.ecology.living,"immature":young,"known_sites":sites/count}
	row.merge(w.deaths)
	return row

static func row(data:Dictionary, columns:Array) -> PackedStringArray:
	var result := PackedStringArray()
	for key in columns:
		var x = data[key]
		result.append("%.9f"%x if x is float else str(x))
	return result

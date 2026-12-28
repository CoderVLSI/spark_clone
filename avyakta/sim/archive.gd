extends RefCounted
## Versioned snapshots of plain simulation data. Never deserialize objects.
const LEGACY := "user://bhuloka-v2.save"
const PATH := "user://bhuloka-v4.save"
const VERSION := 4

static func sections(w) -> Dictionary:
	return {"minds":w.minds,"civilization":w.civilization,"geology":w.geology,"gifts":w.gifts,"world":w,"disasters":w.disasters,"trial":w.trial,"avatar":w.avatar,"forecast":w.forecast,"society":w.society,"ecology":w.ecology,"lineage":w.lineage,"tradition":w.tradition}

static func fields(part) -> Array:
	var names := []
	for p in part.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not part.get(p.name) is Object:
			names.append(p.name)
	return names

static func snapshot(w) -> Dictionary:
	var data := {"version":VERSION,"rng":w._rng.state,"wildlife_rng":w.ecology._rng.state}
	var parts := sections(w)
	for key in parts:
		var obj = parts[key]
		data[key] = {}
		for name in fields(obj):
			data[key][name] = obj.get(name)
	return data

static func save(w, path := PATH) -> bool:
	var temp := path+".tmp"
	var f := FileAccess.open(temp,FileAccess.WRITE)
	if not f:
		return false
	var payload := var_to_bytes(snapshot(w))
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	digest.update(payload)
	var ok := f.store_buffer(digest.finish()) and f.store_buffer(payload)
	f.flush()
	ok = ok and f.get_error() == OK
	f.close()
	if not ok:
		return false
	var dir := DirAccess.open("user://")
	if FileAccess.file_exists(path) and dir.rename(path,path+".bak") != OK:
		return false
	return dir.rename(temp,path) == OK

static func restore(w, path := PATH) -> bool:
	# Leave v2/v3 files intact for reversible upgrades.
	var candidates := [path,path+".bak"]
	if path==PATH and not FileAccess.file_exists(PATH) and not FileAccess.file_exists(PATH+".bak"):
		candidates = [LEGACY,LEGACY+".bak"]
	for candidate in candidates:
		if not FileAccess.file_exists(candidate):
			continue
		var f := FileAccess.open(candidate,FileAccess.READ)
		if not f or f.get_length() <= 32 or f.get_length() > 134217728:
			continue
		var check := f.get_buffer(32)
		var payload := f.get_buffer(f.get_length()-32)
		var digest := HashingContext.new()
		digest.start(HashingContext.HASH_SHA256)
		digest.update(payload)
		if digest.finish() != check:
			continue
		var data = bytes_to_var(payload)
		if not data is Dictionary or data.get("version") not in [2,3,VERSION]:
			continue
		# The optional home-island hazard clock was introduced after v4.
		if not data.has("disasters"):
			var clock = w.Disasters.new()
			data.disasters = {}
			for field in fields(clock):
				data.disasters[field] = clock.get(field)
		if data.version == VERSION and data.get("avatar") is Dictionary:
			data.avatar.merge({"journey":{}})
		if data.version < VERSION:
			for key in ["trial","avatar"]:
				var fresh = w.Trial.new() if key=="trial" else w.Avatar.new()
				data[key] = {}
				for field in fields(fresh):
					data[key][field] = fresh.get(field)
		var legacy: bool = data.version == 2
		if legacy and data.get("world") is Dictionary and data.get("lineage") is Dictionary:
			var causes := {"age":0,"hunger":0,"fire":0,"flood":0,"war":0}
			for life in data.lineage.get("records",{}).values():
				if life.get("cause") in causes:
					causes[life.cause] += 1
			var shared := 0
			for a in data.world.get("agents",[]):
				shared += int(a.get("karma",0))
			data.world.merge({"research_seed":108,"allow_sharing":true,"recall_sites":false,
				"shares":shared,"recalled_births":0,"deaths":causes})
			data.forecast = snapshot(w).forecast.duplicate(true)
		if not data.has("world"):
			continue
		var parts := sections(w)
		var missing := []
		for key in ["minds","civilization","geology","gifts"]:
			if not data.has(key):
				missing.append(key)
				var fresh = parts[key].get_script().new()
				data[key] = {}
				for name in fields(fresh): data[key][name] = fresh.get(name)
		var valid := data.get("rng") is int and data.get("wildlife_rng") is int
		for key in parts:
			if not data.get(key) is Dictionary or not data[key].has_all(fields(parts[key])):
				valid = false
		if not valid or data.world.agents.size() != w.agents.size():
			continue
		for key in parts:
			var obj = parts[key]
			for name in fields(obj):
				var value = data[key][name]
				if value is Array:
					obj.get(name).assign(value)
				else:
					obj.set(name,value)
		if "minds" in missing: w.minds.setup(w)
		if "civilization" in missing: w.civilization.setup(w)
		if legacy:
			w.forecast.setup(w)
		w._rng.state = data.rng
		w.ecology._rng.state = data.wildlife_rng
		return true
	return false

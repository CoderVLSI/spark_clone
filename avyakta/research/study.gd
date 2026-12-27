extends SceneTree
## godot --headless -s research/study.gd -- DIR FIRST_SEED COUNT 60 A,B,C,D,F,U,N,R,S 30
const World = preload("res://sim/world.gd")
const POLICIES := {"A":"scripted", "B":"no_self", "C":"adaptive", "D":"no_memory",
	"F":"frozen", "U":"adaptive", "N":"scripted", "R":"scripted", "S":"scripted"}
const MEMORY := {"N":"none", "R":"accurate", "S":"shuffled"}
const STATS := ["mean_hunger","mean_health","post_hunger","early_hunger","late_hunger",
	"hunger_mae","risk_brier","position_mae","food_mae","hp_mae","agency_brier",
	"agency_accuracy","false_agency","ambiguous","predictions","executed","blocked",
	"delayed","replaced","meal_time","meal_path","eligible_births","meals"]
const DESIGN := ["seed","arm","seconds","shift","policy","intervene","recall","residents",
	"ms_per_second","adaptation"]

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 6 or not args[1].is_valid_int() or not args[2].is_valid_int() or not args[3].is_valid_int() or not args[5].is_valid_int():
		printerr("Expected directory first_seed count duration comma_separated_arms shift")
		quit(1)
		return
	var duration := int(args[3])
	var first := int(args[1])
	var count := int(args[2])
	var shift := int(args[5])
	var arms := args[4].split(",")
	var seen := {}
	for arm in arms:
		if not arm in POLICIES or arm in seen:
			printerr("Unknown or duplicate condition ", arm)
			quit(1)
			return
		seen[arm] = true
	if count < 1 or duration < 16 or shift < 0 or shift > duration - 10:
		printerr("Use at least 16 seconds and leave ten seconds after the shift.")
		quit(1)
		return
	var path := args[0].path_join("worlds.csv")
	if FileAccess.file_exists(path):
		printerr("Refusing to overwrite ", path)
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(args[0]))
	var file := FileAccess.open(path, FileAccess.WRITE)
	if not file:
		printerr("Cannot open ", path)
		quit(3)
		return
	file.store_csv_line(DESIGN + STATS)
	for seed_value in range(first, first + count):
		for arm in arms:
			var row := _run(seed_value, arm, duration, shift)
			if row.is_empty():
				quit(4)
				return
			file.store_csv_line(row)
			file.flush()
			if file.get_error() != OK:
				printerr("Write failed at ", path)
				quit(5)
				return
			print("Completed world ", seed_value, " ", arm)
	file.close()
	quit()

func _run(seed_value: int, arm: String, duration: int, shift: int) -> PackedStringArray:
	var policy: String = POLICIES[arm]
	var intervene := arm in ["B", "C", "D", "F"]
	var recall: String = MEMORY.get(arm, "none")
	if arm in MEMORY:
		shift = 0
	var w := World.new()
	w.setup(seed_value)
	w.configure(policy, shift, intervene, recall, duration)
	var start := Time.get_ticks_usec()
	for second in duration:
		w.advance(1.0)
	var cost := (Time.get_ticks_usec() - start) / (1000.0 * duration)
	var stats: Dictionary = w.results()
	var adapt := ""
	if shift and stats.get("early_hunger") != null and stats.get("late_hunger") != null:
		adapt = "%.10f" % (stats.late_hunger - stats.early_hunger)
	var row := PackedStringArray([str(seed_value), arm, str(duration), str(shift), policy,
		str(int(intervene)), recall, str(w.agents.size()), "%.6f" % cost, adapt])
	for key in STATS:
		if not stats.has(key):
			printerr("Missing metric ", key)
			return PackedStringArray()
		var value = stats[key]
		if value == null:
			row.append("")
		elif value is float:
			row.append("%.10f" % value)
		else:
			row.append(str(value))
	return row

extends SceneTree
## godot --headless -s research/run.gd -- <output directory> <first seed> <seed count> <seconds>
const World = preload("res://sim/world.gd")
const Measure = preload("res://sim/measure.gd")

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 4 or not args[1].is_valid_int() or not args[2].is_valid_int() or not args[3].is_valid_int() or int(args[2]) < 1 or int(args[3]) < 1:
		printerr("Expected output_folder first_seed count seconds")
		quit(1)
		return
	var base := args[0]
	var total := int(args[3])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base))
	if FileAccess.file_exists(base.path_join("runs.csv")) or FileAccess.file_exists(base.path_join("panel.csv")):
		printerr("Choose a new output directory to preserve prior experiments.")
		quit(2)
		return
	var runs := FileAccess.open(base.path_join("runs.csv"),FileAccess.WRITE)
	var panel := FileAccess.open(base.path_join("panel.csv"),FileAccess.WRITE)
	if runs == null or panel == null:
		quit(3)
		return
	runs.store_csv_line(Measure.RUN)
	panel.store_csv_line(["seed","recall","sharing"] + Measure.COLUMNS)
	for s in range(int(args[1]),int(args[1])+int(args[2])):
		for arm in 4:
			var w := World.new()
			w.recall_sites = bool(arm%2)
			w.allow_sharing = arm < 2
			w.setup(s)
			var prefix := PackedStringArray([str(s),str(int(w.recall_sites)),str(int(w.allow_sharing))])
			var h := 0.
			var z := 0.
			var reading := {}
			for seconds in total:
				w.advance(1.)
				reading = Measure.sample(w)
				h += reading.mean_hunger
				z += reading.starving_fraction
				panel.store_csv_line(prefix+Measure.row(reading,Measure.COLUMNS))
			reading.merge({"seed":s,"recall":int(w.recall_sites),"sharing":int(w.allow_sharing),
				"seconds":total,"agents":w.agents.size(),"mean_hunger":h/total,"starving_fraction":z/total},true)
			runs.store_csv_line(Measure.row(reading,Measure.RUN))
			panel.flush()
			runs.flush()
			print("seed ",s," arm ",arm+1," mean hunger ",h/total)
	runs.close()
	panel.close()
	quit()

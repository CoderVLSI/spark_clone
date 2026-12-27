extends SceneTree
const Study = preload("res://sim/maya.gd")
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=3 or not args[1].is_valid_int() or not args[2].is_valid_int() or int(args[2])<1:
		printerr("Pass a new folder, first seed and seed count.")
		quit(1)
		return
	var base := args[0]
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(base)) or DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base))!=OK:
		printerr("Choose a new directory for this study.")
		quit(2)
		return
	var rows := []
	var audit := []
	for seed_value in range(int(args[1]),int(args[1])+int(args[2])):
		for cargo in [false,true]:
			var study := Study.new()
			study.setup(seed_value,cargo)
			while study.step(): pass
			var expected := 0
			for i in range(0,study.rows.size(),3):
				var row: Array = study.rows[i]
				if not cargo:
					expected += row[Study.HEAD.find("loss_a")]+row[Study.HEAD.find("loss_b")]
			if study.world.deaths.fire!=expected or study.world.rebirths!=expected or study.deaths!=expected or study.world.agents[0].hp!=1.:
				printerr("Intervention or witness mismatch at seed ",seed_value)
				quit(4)
				return
			rows.append_array(study.rows)
			audit.append_array(study.audit)
	if not Study.write_table(base.path_join("choices.csv"),Study.HEAD,rows) or not Study.write_table(base.path_join("audit.csv"),Study.AUDIT,audit):
		printerr("Could not write complete data.")
		quit(3)
		return
	print("Completed ",args[2]," paired seeds and ",rows.size()," decisions.")
	quit()

extends SceneTree
## One ten-agent request, counted against the app's ordinary local limit.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var planner := preload("res://ai/gemini.gd").new()
	root.add_child(planner)
	if OS.get_environment("GEMINI_API_KEY").is_empty():
		print("Skipped live Gemini benchmark. GEMINI_API_KEY is unset.")
		quit(2)
		return
	var w := preload("res://sim/world.gd").new()
	w.setup(108)
	w.advance(8)
	var batch := w.observations().slice(0,planner.BATCH)
	var start := Time.get_ticks_msec()
	planner.decisions.connect(func(items):
		print("%d valid decisions, %d ms, %d input characters"%[items.size(),Time.get_ticks_msec()-start,JSON.stringify(batch).length()]))
	planner.consider(batch)
	while not planner._expected.is_empty():
		await create_timer(.1).timeout
	print(planner.status)
	quit(0 if planner.status.contains("plans") else 1)

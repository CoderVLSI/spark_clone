extends SceneTree
const Study = preload("res://sim/maya.gd")
const Page = preload("res://visuals/maya.gd")

func _initialize() -> void:
	run.call_deferred()

func press(page,code:int) -> void:
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = code
	page.handle(null,key)

func shot(tag:String) -> void:
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://maya-stage-"+tag+".png")

func run() -> void:
	var page := Page.new()
	root.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.study = Study.new()
	page.study.setup(108)
	press(page,KEY_V)
	assert(page.viewing_stage and page.stage.own_world_3d and page.stage.people.size()==2)
	page.advance(1.95)
	await shot("walking")
	var first: Array = page.study.rows.duplicate(true)
	press(page,KEY_SPACE)
	await shot("result")
	var index := 0
	while page.study.completed<24:
		press(page,KEY_RIGHT)
		var row:Array = page.study.rows.back()
		for i in 2:
			assert(page.stage.people[i].visible==not bool(row[8+i]))
		if row[8]+row[9]==1 and index==0:
			index = page.study.completed
			await shot("death")
			press(page,KEY_X)
			assert(page.stage.people[0].visible and page.stage.people[1].visible)
			await shot("cargo")
			press(page,KEY_X)
	assert(index>0)
	var saved:Array = page.study.rows.duplicate(true)
	press(page,KEY_V)
	press(page,KEY_V)
	assert(page.study.rows==saved)
	var fresh := Study.new()
	fresh.setup(108)
	while fresh.step(): pass
	assert(page.study.rows==fresh.rows and page.study.audit==fresh.audit)
	assert(first==saved.slice(0,3))
	print("PASS 3D replay, mortality, cargo, independent viewport and identical study evidence")
	quit()

extends SceneTree

class Fixture:
	var data := {"seed":70001,"round":0,"arms":[],"last":"", "deaths":0, "mode":"Mortality","rich":"A"}
	func frame() -> Dictionary:
		return data

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var page := preload("res://visuals/maya.gd").new()
	page.study = Fixture.new()
	root.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var f:Dictionary = page.study.data
	for title in ["Unexposed","Association","Inquiry"]:
		f.arms.append({"label":title,"choice":"A","switches":0,"earned":0,"history":[],"risk_a":.5,"risk_b":.5,"keep_a":.5,"keep_b":.5})
	for i in 25:
		f.round = i
		if i>0:
			for j in 3:
				var a:Dictionary = f.arms[j]
				a.history.append(0. if j==0 else .6*sin(i*j*.41))
		page.queue_redraw()
		await process_frame
		assert(f.round==i and f.arms[2].history.size()==i)
	if DisplayServer.get_name() != "headless" and "--ui-preview" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://maya-ui-preview.png")
	print("PASS observer screen at rounds 0–24, read-only histories")
	quit()

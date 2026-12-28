extends Node
## Presentation follows the fixed simulation clock, including manual events.
const SOUNDS := {"earthquake":preload("res://assets/sound/quake.wav"),
	"lightning":preload("res://assets/sound/thunder.wav"),
	"volcano":preload("res://assets/sound/eruption.wav")}
var audio := AudioStreamPlayer.new()
var banner := Label.new()
var effects
var sounded := -1

func setup(scene) -> void:
	add_child(audio)
	audio.volume_db = -10.
	scene.panel(banner,Vector2.ZERO,18)
	banner.add_theme_color_override("font_color",Color("ffd48c"))
	banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner.hide()

func trigger(scene,index:int) -> void:
	var d = scene.world.disasters
	if not d.trigger(scene.world,d.CYCLE[index]):
		var text := "Wait for the current disaster to pass."
		if scene.world.avatar.active: scene.pilgrim.display.tell(text)
		else: scene.notify(text)
		return
	if not scene.world.avatar.active:
		scene.view(1)
		scene.focus = Vector3(d.center.x,4 if index==1 else 2,d.center.y)
		scene.yaw = atan2(d.center.x,d.center.y)
		scene.pitch = .58 if index!=1 else .32
		scene.distance = 56.
		scene.update_camera()
	sync(scene)

func sync(scene) -> void:
	var d = scene.world.disasters
	var active:bool = d.enabled and d.kind!=""
	var visible_here:bool = active and scene.island.visible and not scene.lab.visible and not scene.atlas.visible
	if active and (not is_instance_valid(effects) or effects.get_parent()!=scene.island):
		effects = preload("res://visuals/calamity.gd").new()
		scene.island.add_child(effects)
	if is_instance_valid(effects) and effects.get_parent()==scene.island: effects.sync(scene.world)
	banner.visible = visible_here and not scene.expedition.active
	if banner.visible:
		banner.text = d.message()
		banner.reset_size()
		banner.position = Vector2((scene.get_viewport().get_visible_rect().size.x-banner.size.x)/2.,90 if not scene.world.avatar.active or scene.stopped else 26)
	scene.cam.h_offset = 0.
	scene.cam.v_offset = 0.
	audio.stream_paused = scene.stopped or not visible_here
	if not active or d.age<0.:
		audio.stop()
		return
	if not visible_here: return
	if sounded!=d.sequence:
		sounded = d.sequence
		audio.stream = SOUNDS[d.kind]
		if d.age<audio.stream.get_length(): audio.play(d.age)
	if d.kind=="earthquake":
		var shake := .045*minf(1.,d.duration-d.age)
		scene.cam.h_offset = shake*sin(d.age*26.)
		scene.cam.v_offset = shake*cos(d.age*31.)

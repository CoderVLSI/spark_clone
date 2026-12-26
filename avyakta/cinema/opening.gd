extends CanvasLayer

signal finished
const LINES = preload("res://cinema/lines.json")
var sky := ColorRect.new()
var subtitle := Label.new()
var speaker := Label.new()
var hint := Label.new()
var voice := AudioStreamPlayer.new()
var music := AudioStreamPlayer.new()
var cue := -1
var elapsed := 0.
var segment := 0.
var duration := 1.
var phase := 0.
var running := false
var silent := false

func _ready() -> void:
	layer = 5
	add_child(sky)
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sky.material = ShaderMaterial.new()
	sky.material.shader = preload("res://cinema/creation.gdshader")
	for label in [speaker,subtitle,hint]:
		add_child(label)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		label.add_theme_color_override("font_shadow_color",Color.BLACK)
		label.add_theme_constant_override("shadow_outline_size",6)
		label.add_theme_color_override("font_color",Color("ffda98"))
	speaker.add_theme_font_size_override("font_size",17)
	subtitle.add_theme_font_size_override("font_size",28)
	subtitle.add_theme_color_override("font_color",Color("fff7df"))
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.text = "SPACE    /    Skip"
	hint.add_theme_font_size_override("font_size",15)
	add_child(voice)
	add_child(music)
	music.stream = preload("res://cinema/dawn.ogg")
	music.volume_db = -5.
	visible = false

func begin(mute := false) -> void:
	silent = mute
	visible = true
	running = true
	cue = -1
	elapsed = 0
	phase = 0
	if not silent:
		music.play()
	next_line()

func next_line() -> void:
	cue += 1
	segment = 0.
	if cue >= LINES.data.size():
		stop()
		return
	var line: Dictionary = LINES.data[cue]
	speaker.text = line.speaker.to_upper()
	subtitle.text = line.text
	var path := "res://cinema/line%d.mp3" % cue
	duration = 2.1 + line.text.length()*.066
	if ResourceLoader.exists(path):
		voice.stream = load(path)
		duration = voice.stream.get_length()+1.25
		if not silent:
			voice.play()

func advance(dt: float) -> void:
	if not running:
		return
	elapsed += dt
	segment += dt
	if segment >= duration and not voice.playing:
		next_line()
		if not running:
			return
	var u := clampf(segment/duration,0,1)
	phase = cue+u
	var size := get_viewport().get_visible_rect().size
	speaker.position.y = size.y*.75
	subtitle.position.y = size.y*.795
	subtitle.offset_left = size.x*.12
	subtitle.offset_right = -size.x*.12
	hint.position.y = size.y*.948
	var opacity := smoothstep(0.,.32,segment)*(1.-smoothstep(duration-.52,duration,segment))
	subtitle.modulate.a = opacity
	speaker.modulate.a = opacity
	sky.material.set_shader_parameter("phase",phase)
	sky.material.set_shader_parameter("clock",elapsed)
	music.volume_db = -5.-50.*smoothstep(5.,6.,phase)

func stop() -> void:
	music.stop()
	voice.stop()
	visible = false
	running = false
	finished.emit()

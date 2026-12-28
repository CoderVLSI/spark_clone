extends Node
## Compressed celestial clock. All lighting and motion follow simulation time,
## including pause, replay, and loading a save. No simulation RNG is consumed.
const DAY := 240.
const MONTH := DAY * 8.
const YEAR := DAY * 24.
const CONJUNCTION := 532.
const SUN_RADIUS := .049
const MOON_RADIUS := .052
const SEASONS := ["Vasanta", "Grishma", "Varsha", "Sharad", "Hemanta", "Shishira"]
const PHASES := ["New moon", "Waxing crescent", "First quarter", "Waxing gibbous",
	"Full moon", "Waning gibbous", "Last quarter", "Waning crescent"]
# Spring, summer, monsoon, autumn, pre-winter and winter.
const CLOUDS := [.39, .26, .78, .32, .46, .57]
const MIST := [1., 1.24, 1.7, .77, 1.12, 1.52]
const TINT := ["fff9e6", "ffe1aa", "cedcf6", "ffeed6", "e8e2fb", "c9e9ff"]
var phase := ""
var season := ""
var moon_phase := ""
var weather := ""
var eclipse := false
var sun_dir := Vector3.ZERO
var moon_dir := Vector3.ZERO
var _key: DirectionalLight3D
var _env: Environment
var _sky: ShaderMaterial
var _density := .0017
var _last := -1.

func setup(sun: DirectionalLight3D, env: Environment) -> void:
	_key = sun
	_env = env
	_density = env.fog_density if env.fog_enabled else .0017
	_sky = ShaderMaterial.new()
	_sky.shader = preload("res://visuals/cosmos.gdshader")
	_sky.set_shader_parameter("sun_radius", SUN_RADIUS)
	_sky.set_shader_parameter("moon_radius", MOON_RADIUS)
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = _sky
	env.sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_sky_affect = 0.
	_last = -1.
	sync(0.)

func sync(elapsed: float) -> void:
	if _sky == null or not is_finite(elapsed) or _last == elapsed: return
	_last = elapsed
	var day := fposmod(elapsed, DAY) / DAY
	var year := fposmod(elapsed, YEAR) / YEAR
	var lunar := fposmod(elapsed-CONJUNCTION, MONTH) / MONTH
	var current := floori(year*6)
	var next := (current+1)%6
	var fade := smoothstep(.72, 1., fposmod(year*6,1.))
	season = SEASONS[current]
	moon_phase = PHASES[roundi(lunar*8)%8]
	var cloud := lerpf(CLOUDS[current], CLOUDS[next], fade)
	cloud = clampf(cloud+.12*sin(TAU*year*31.)-.06*sin(TAU*year*57.), .14, .92)
	weather = "Overcast" if cloud>.68 else ("Cloudy" if cloud>.46 else ("Fair" if cloud>.26 else "Clear"))
	var mist := lerpf(MIST[current], MIST[next], fade)
	var tint := Color(TINT[current]).lerp(Color(TINT[next]),fade)
	# An inclined sky path puts the dawn above the distant peaks. The moon
	# lags the sun, so its lit limb follows the solar direction each night.
	var arc := day*TAU+.26
	var tilt := .69-.16*sin(TAU*year)
	var axis := Vector3(cos(tilt),sin(tilt),0.)
	var rising := Vector3.FORWARD.rotated(Vector3.UP,-.36)
	axis = axis.rotated(Vector3.UP,-.36)
	sun_dir = rising.rotated(axis,arc)
	moon_dir = rising.rotated(axis,arc-TAU*lunar)
	var gap := sun_dir.distance_to(moon_dir)
	eclipse = gap<SUN_RADIUS+MOON_RADIUS and sun_dir.y>0
	var shadow := 1.-smoothstep(0.,SUN_RADIUS+MOON_RADIUS,gap)
	var light := smoothstep(-.11,.36,sun_dir.y)*(1.-shadow*.96)
	var gold := (1.-smoothstep(.17,.47,absf(sun_dir.y)))*smoothstep(-.22,.07,sun_dir.y)
	phase = "Day" if sun_dir.y>.33 else ("Night" if sun_dir.y<-.16 else ("Dawn" if cos(arc)>0. else "Dusk"))
	var moonlight := smoothstep(-.03,.55,moon_dir.y)*(.5-.5*sun_dir.dot(moon_dir))
	var key_dir := sun_dir if sun_dir.y>0. else moon_dir
	key_dir.y = maxf(key_dir.y,.14)
	_key.basis = Basis.looking_at(-key_dir.normalized(),Vector3.UP)
	_key.light_color = Color("a8c8ff").lerp(Color("fff4db").lerp(Color("ffbc79"),gold),light)
	_key.light_energy = (.22+.22*moonlight+.64*light)*(1.-.36*cloud)
	_env.ambient_light_color = Color("99b6ed").lerp(Color("e3ecff")*tint,light)
	_env.ambient_light_energy = .41+.11*light+.04*moonlight
	_env.fog_light_color = Color("354476").lerp(Color("bad7e4").lerp(Color("edb2aa"),gold)*tint,light)
	_env.fog_density = _density*mist*(.9+.2*cloud)
	_sky.set_shader_parameter("solar",sun_dir)
	_sky.set_shader_parameter("lunar",moon_dir)
	_sky.set_shader_parameter("cover",cloud)
	_sky.set_shader_parameter("daylight",light)
	_sky.set_shader_parameter("glow",gold)
	_sky.set_shader_parameter("shadow",shadow)
	_sky.set_shader_parameter("spin",TAU*(day+year))
	_sky.set_shader_parameter("clock",TAU*year)

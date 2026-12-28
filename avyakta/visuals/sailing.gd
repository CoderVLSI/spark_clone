extends RefCounted
## Portable sail and oar craft. Heading, inertia and the chart point survive saves.
var boat:Node3D
var surf:AudioStreamPlayer
var active := false
var orbit := .46
var elevation := .32
var wind := 0.
var strength := 0.
var stranded := false

func launch(scene,restoring:=false) -> void:
	var trip = scene.expedition
	var j:Dictionary = trip.state
	if not open_water(scene.terrain,j.point):
		trip.tell("Swim into open water to launch. Leave space around the hull.")
		return
	if boat==null:
		boat = preload("res://visuals/boat.gd").new()
		trip.wayside.add_child(boat)
		boat.setup()
		surf = AudioStreamPlayer.new()
		surf.stream = preload("res://assets/sound/surf.wav")
		surf.volume_db = -17.
		boat.add_child(surf)
	boat.show()
	surf.play()
	active = true
	trip.flying = false
	trip.guided = false
	trip.first = false
	trip.chart.hide()
	trip.wayside.groves.show()
	trip.wayside.groves.refresh(j.point)
	scene.cam.near = .08
	scene.cam.far = 9000.
	scene.cam.fov = 60.
	j.zone = "boat"
	if not restoring: j.sail_speed = 0.
	j.merge({"sail_speed":0.})
	orbit = .46
	elevation = .32
	stranded = false

func stop() -> void:
	if boat!=null:
		boat.hide()
		surf.stop()
	active = false

func open_water(t,p:Vector2) -> bool:
	if p.length()<58. or maxf(absf(p.x),absf(p.y))>7996.: return false
	for offset in [Vector2.ZERO,Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
		if t.floor_at(p+offset*3.)>-.75: return false
	return true

func steer(scene,dt:float,turn:float,throttle:float) -> void:
	var trip = scene.expedition
	var j:Dictionary = trip.state
	var elapsed:float = scene.world.elapsed
	wind = wrapf(1.1+sin(elapsed*.035)*1.26+elapsed*.007,-PI,PI)
	strength = 10.+4.*sin(elapsed*.12)+1.2*sin(elapsed*.51)
	if dt<=0: return
	trip.yaw = wrapf(trip.yaw+turn*dt*1.06,-PI,PI)
	var drive := clampf((cos(wind-trip.yaw)+1.)*.5,0.,1.)
	# Row into a headwind. With the wind behind the boat the sail also pulls.
	var top := 3.8+strength*drive
	var target := top*throttle if throttle>=0. else throttle*2.6
	j.sail_speed = move_toward(j.sail_speed,target,dt*(6. if throttle<0 else 3.2))
	var motion:Vector2 = Vector2.UP.rotated(-trip.yaw)*j.sail_speed*dt
	var steps := maxi(1,ceili(motion.length()/.45))
	for i in steps:
		var p:Vector2 = j.point+motion/steps
		if not open_water(scene.terrain,p):
			j.sail_speed = 0.
			stranded = true
			return
		if motion.length_squared()>0.: stranded = false
		j.point = p

func update(scene,dt:float) -> void:
	var trip = scene.expedition
	steer(scene,dt,float(Input.is_key_pressed(KEY_A))-float(Input.is_key_pressed(KEY_D)),
		float(Input.is_key_pressed(KEY_W))-float(Input.is_key_pressed(KEY_S)))
	var j:Dictionary = trip.state
	trip.wayside.groves.refresh(j.point)
	surf.stream_paused = scene.stopped
	surf.volume_db = -17.+minf(9.,absf(j.sail_speed)*.65)
	surf.pitch_scale = .86+minf(.45,absf(j.sail_speed)*.032)
	boat.position = Vector3(j.point.x,0.,j.point.y)
	boat.rotation.y = trip.yaw
	boat.animate(scene.world.elapsed,absf(j.sail_speed),wrapf(wind-trip.yaw,-PI,PI))
	var body = trip.wayside.model
	body.position = boat.position+boat.basis*boat.FEET
	body.rotation = Vector3(0.,trip.yaw+PI,0.)
	body.animate(dt,false,false,false)
	var aim := boat.position+Vector3.UP*1.95
	var theta:float = trip.yaw+orbit
	var ray := Vector3(sin(theta)*cos(elevation),sin(elevation),cos(theta)*cos(elevation))
	var eye := aim+ray*10.6
	eye.y = maxf(eye.y,scene.terrain.floor_at(Vector2(eye.x,eye.z))+1.2)
	scene.cam.position = eye
	scene.cam.look_at(aim)
	trip.mode = "Sailing   %.1f m/s"%absf(j.sail_speed)

func controls() -> String:
	if stranded: return "Shallows     S   Reverse     A / D   Turn     Z   Swim"
	var bearing := posmod(roundi(-rad_to_deg(wind)),360)
	return "Wind to %03d°   %.1f m/s     W   Sail     S   Reverse     A / D   Turn     Mouse   Orbit     Z   Swim     G   Fly"%[bearing,strength]

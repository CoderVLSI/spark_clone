extends RefCounted
## One continuous coordinate system. Detailed areas retain their own interaction
## rules. Crossing a boundary hands the same point and heading to the next one.
const HOME_EDGE := 46.5

func begin(scene) -> void:
	var t = scene.terrain
	if not t.formed: t.build()
	if t.ground.get_parent()==t: t.ground.reparent(scene,false)
	scene.island.regional(true)
	scene.cam.far = 8800.

func end(scene) -> void:
	var t = scene.terrain
	if t.formed and t.ground.get_parent()!=t: t.ground.reparent(t,false)
	scene.island.regional(false)
	scene.cam.far = 1600.

func approach(scene,dt:float) -> void:
	var trip = scene.expedition
	var t = scene.terrain
	var p:Vector2 = trip.state.point
	var home:bool = p.length()<1300. and not trip.chart.visible
	scene.island.visible = home
	scene.island.daylight.hide()
	scene.pilgrim.model.hide()
	scene.island.process_mode = Node.PROCESS_MODE_INHERIT if home else Node.PROCESS_MODE_DISABLED
	if home: scene.island.sync(scene.world,dt)
	var pass_ = scene.passage
	var close:bool = p.distance_to(t.valley_site)<1400. and not trip.chart.visible
	if close:
		pass_.prepare(scene)
		var valley = pass_.valley
		valley.show()
		valley.daylight.hide()
		valley.model.hide()
		valley.grow(scene.world.society.regions[2].settlement_level)
		valley.sync(scene.world.elapsed,dt,pass_.state)
	elif pass_.valley!=null:
		pass_.valley.hide()

func clear(scene) -> void:
	if scene.passage.valley!=null: scene.passage.valley.hide()
	scene.island.daylight.show()

func outside(scene) -> void:
	var pass_ = scene.passage
	var pilgrim = scene.pilgrim
	var trip = scene.expedition
	var from_pass:bool = pass_.active
	var p:Vector2 = pass_.state.pos+scene.terrain.valley_site if from_pass else pilgrim.shore_exit
	if from_pass:
		if scene.terrain.on_plateau(p): return
		# The B shortcut should reopen just inside the valley after hiking out.
		var inset:Vector2 = scene.terrain.VALLEY_EDGE-Vector2.ONE*2.
		pass_.state.pos = pass_.state.pos.clamp(-inset,inset)
	elif p.length()<=HOME_EDGE: return
	var heading:float = pass_.yaw if from_pass else pilgrim.yaw
	var look:float = pass_.pitch if from_pass else pilgrim.pitch
	var eyes:bool = pass_.first if from_pass else pilgrim.first_person
	if not from_pass:
		# Keep the return point on the dry side of the beach.
		scene.world.avatar.pos = p.normalized()*HOME_EDGE
	trip.state.point = p
	trip.state.zone = "foot"
	trip.state.yaw = heading
	trip.enter(scene,true)
	trip.first = eyes
	trip.pitch = look
	trip.update(scene,0.)

func inside(scene,landing:=false) -> bool:
	var t = scene.terrain
	var trip = scene.expedition
	var p:Vector2 = trip.state.point
	var eyes:bool = trip.first and not landing
	var angle:float = -.085 if landing else trip.pitch
	if p.length()<=HOME_EDGE:
		var pilgrim = scene.pilgrim
		pilgrim._build_colliders(scene.island)
		for i in 4: p = pilgrim._resolve(scene.world,p).limit_length(HOME_EDGE)
		scene.world.avatar.pos = p
		scene.world.avatar.facing = Vector2.UP.rotated(-trip.yaw)
		pilgrim.first_person = eyes
		pilgrim.yaw = trip.yaw
		pilgrim.pitch = angle
		trip.leave(scene)
		return true
	if t.on_plateau(p):
		var pass_ = scene.passage
		pass_.prepare(scene)
		pass_.state.pos = pass_._resolve(p-t.valley_site)
		pass_.yaw = trip.yaw
		pass_.pitch = angle
		pass_.first = eyes
		trip.valley(scene)
		return true
	return false

func surface(t,p:Vector2) -> float:
	if p.length()<56.:
		return lerpf(.76,-1.45,smoothstep(47.4,53.,p.length()))
	return t.floor_at(p)

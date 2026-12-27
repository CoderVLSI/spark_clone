extends SceneTree

class Fixture:
	extends Node3D
	var world := preload("res://sim/world.gd").new()
	var hud := CanvasLayer.new()
	var cam := Camera3D.new()
	var terrain := preload("res://visuals/bhuloka.gd").new()
	var island := preload("res://visuals/island.gd").new()
	var stopped := false

	func setup() -> void:
		add_child(hud)
		add_child(cam)
		add_child(terrain)
		add_child(island)
		world.setup(108)
		island.library.human = load("res://assets/models/human.glb")

	func toggle_world() -> void:
		terrain.build()
		terrain.visible = not terrain.visible
		island.visible = not terrain.visible

func _initialize() -> void:
	run.call_deferred()

func key(p, scene, code: int) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	p.handle(scene,event)

func run() -> void:
	var s = Fixture.new()
	root.add_child(s)
	s.setup()
	var p := preload("res://visuals/pilgrim.gd").new()
	p.setup(s)
	var a = s.world.avatar
	a.active = true
	p.enter(s)
	assert(p.display.visible and p.model.visible and p.model.get_parent() == s.island)
	var mouse := InputEventMouseMotion.new()
	mouse.relative = Vector2(260,-114)
	p.handle(s,mouse)
	p.update(s,.1)
	assert(a.facing.x > 0 and s.cam.global_basis.z.y < 0.)
	key(p,s,KEY_V)
	assert(p.first_person and not p.model.visible)
	key(p,s,KEY_V)
	key(p,s,KEY_H)
	assert(not p.display.visible)
	key(p,s,KEY_H)
	# Walking does not tunnel through stairs or trunks, even over long steps.
	s.world.trees.assign([Vector2(6,4)])
	s.world.fruit.assign([3])
	a.pos = Vector2(0,3)
	p._step(s.world, Vector2(0,-12))
	assert(a.pos.y>0 and a.pos.y<1)
	a.pos = Vector2(2,4)
	p._step(s.world, Vector2(8,0))
	assert(a.pos.x>4 and a.pos.x<5)
	key(p,s,KEY_E)
	assert(a.food == 1 and s.world.fruit[0] == 2)
	s.stopped = true
	key(p,s,KEY_Q)
	assert(a.food == 1)
	s.stopped = false
	a.hunger = .68
	key(p,s,KEY_Q)
	assert(a.food == 0 and a.hunger < .2)
	a.pos = Vector2(38,0)
	p._step(s.world, Vector2(20,0))
	assert(a.pos.length()<=46.501)
	var hunger: float = a.hunger
	key(p,s,KEY_G)
	p.update(s,.25)
	assert(p.display.flying and s.cam.position.y>100 and a.hunger == hunger)
	key(p,s,KEY_G)
	assert(not p.display.flying and p.model.is_visible_in_tree())
	a.health = .01
	a.hunger = 1.
	p.update(s,.2)
	assert(a.lives == 2 and a.pos == a.SPAWN)
	p.leave(s)
	assert(not p.model.visible and not p.display.visible)
	print("PASS avatar camera, visibility, collision, actions, pause, flight, rebirth")
	quit()

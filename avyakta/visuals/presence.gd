extends Control
## The human participant's display. World data remains owned by the simulation.
var world
var heading := 0.0
var message := ""
var until := 0
var paused := false
var flying := false
var location := Vector2.ZERO
var altitude := 0.
var first_person := false
var font := ThemeDB.fallback_font
const INK := Color("fff5dc")
const GOLD := Color("ffcc72")
const JADE := Color("7be8cd")
const MUTED := Color("bfd5cf")
const NIGHT := Color("071d2bee")

func tell(text: String, seconds := 3.) -> void:
	message = text
	until = Time.get_ticks_msec()+roundi(seconds*1000)
	queue_redraw()

func label(p: Vector2, text: String, pt := 16, color := INK, width := -1, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(font,p,text,align,width,pt,color)

func meter(x:float, title:String, amount:float, tint:Color) -> void:
	label(Vector2(x,98),title,15,MUTED)
	label(Vector2(x+78,98),"%d%%"%roundi(100*amount),15,INK,50,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(x,110,128,5),Color("34515a"))
	draw_rect(Rect2(x,110,128*clampf(amount,0,1),5),tint)

func map_point(p: Vector2) -> Vector2:
	return Vector2(size.x-119,119)+p*1.64

func compass() -> void:
	var c := map_point(Vector2.ZERO)
	draw_circle(c,94,NIGHT)
	draw_arc(c,91,0,TAU,80,GOLD,1.2,true)
	draw_circle(c,78,Color("234440"))
	draw_arc(c,78,0,TAU,80,MUTED,1,true)
	var disaster = world.disasters
	if disaster.kind:
		var centre := map_point(disaster.center)
		draw_circle(centre,disaster.radius*1.64,Color("ff6b365c"))
		draw_arc(centre,disaster.radius*1.64,0,TAU,48,Color("ff9e57"),2.,true)
	for path in world.geology.channels:
		for i in range(1,path.size()): draw_line(map_point(path[i-1]),map_point(path[i]),Color("58beec"),2.)
	for path in world.geology.rifts:
		for i in range(1,path.size()): draw_line(map_point(path[i-1]),map_point(path[i]),Color("ef796b"),1.5)
	for cone in world.geology.cones: draw_circle(map_point(cone.center),5,Color("b08873"))
	for lotus in world.gifts.lotuses: draw_circle(map_point(lotus.pos),4,Color("ff85ce"))
	for p in world.hazards:
		draw_circle(map_point(p),6.7,Color("ef795b") if world.flooding else Color("599ec9"))
	for i in world.trees.size():
		var p: Vector2 = world.trees[i]
		if p in world.fires:
			draw_circle(map_point(p),5,Color("ff653d"))
		elif world.fruit[i]>0:
			draw_circle(map_point(p),3,GOLD)
	for a in world.agents:
		draw_circle(map_point(a.pos),1.35,Color("dbe2d59c"))
	draw_rect(Rect2(map_point(world.SHRINE)-Vector2.ONE*7,Vector2.ONE*14),Color("ce7754"))
	label(c+Vector2(-5,-78),"N",13,INK)
	var me := map_point(world.avatar.pos)
	var d := Vector2.UP.rotated(-heading)
	draw_circle(me,8,Color("081e26"))
	draw_colored_polygon(PackedVector2Array([me+d*12,me+d.rotated(2.3)*8,me,me+d.rotated(-2.3)*8]),JADE)

func _draw() -> void:
	if world == null: return
	var a = world.avatar
	var cx := size.x/2.
	var h := size.y
	draw_rect(Rect2(25,25,345,138),NIGHT)
	draw_rect(Rect2(25,25,3,138),GOLD)
	label(Vector2(48,57),"A V A T Ā R A    /    "+("SUBTLE FORM" if flying else "LIFE   %d"%a.lives),18,GOLD)
	if flying:
		label(Vector2(48,94),"Bhūloka     ·     %.2f km from home"%(location.length()*.001),18)
		label(Vector2(48,134),"Altitude    %d m"%roundi(altitude),16,JADE)
	else:
		meter(48,"Health",a.health,JADE)
		meter(212,"Hunger",a.hunger,GOLD)
		label(Vector2(48,145),"Fruit   %d     /     Gifts   %d"%( [a.food,a.gifts] ),16)
		compass()
		if first_person:
			draw_circle(size*.5,3,INK)
			draw_arc(size*.5,4,0,TAU,20,NIGHT,1)
	if paused:
		draw_rect(Rect2(cx-80,25,160,44),NIGHT)
		label(Vector2(cx-80,54),"PAUSED",18,GOLD,160,HORIZONTAL_ALIGNMENT_CENTER)
	var hint := "WASD Move   Shift Run   O Source   U Inquiry   V View   B Valley   G Fly   M Map   Z Sail   C Robes   Y Māyāsura   P Witness"
	var action := ""
	if flying:
		hint = "WASD   Fly      Shift   Swift flight      E / Q   Rise / Lower      Mouse   Look      G   Return to body      P   Witness"
	else:
		var nearby: Dictionary = a.nearby(world)
		var tree: int = a.tree(world)
		if tree >= 0:
			action = "E   Gather fruit   ·   %d left       "%world.fruit[tree]
		if not nearby.is_empty():
			action += "Enter   Talk to %s      T   Story       "%nearby.name
			if not a.journey.get("travel",{}).get("stories",{}).is_empty(): action += "R   Retell       "
		if a.food > 0:
			action += "Q   Eat       F   Offer fruit"
		if action.is_empty():
			action = "Gold dots mark fruit trees     ·     Approach a resident and press Enter to talk"
		if world._danger(a.pos)<4 or a.pos.distance_to(world._nearest_fire(a.pos))<world.FIRE_RADIUS:
			action = "Danger    ·    Move to safe ground"
	if Time.get_ticks_msec()<until and not message.is_empty():
		var lines := font.get_multiline_string_size(message,HORIZONTAL_ALIGNMENT_CENTER,750,19)
		var y := h-140-lines.y-42
		draw_rect(Rect2(cx-400,y,800,lines.y+36),NIGHT)
		draw_multiline_string(font,Vector2(cx-375,y+36),message,HORIZONTAL_ALIGNMENT_CENTER,750,19,-1,INK)
	draw_rect(Rect2(cx-537,h-114,1074,84),NIGHT)
	label(Vector2(cx-510,h-80),action if not flying else "Subtle form    /    The island continues below",19,JADE,1020,HORIZONTAL_ALIGNMENT_CENTER)
	label(Vector2(cx-510,h-49),hint,16,INK,1020,HORIZONTAL_ALIGNMENT_CENTER)

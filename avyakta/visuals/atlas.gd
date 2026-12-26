extends Control
## Political atlas. Regions are influence areas and can overlap.
var world
var ink := Color("f9ead0")
var sea := Color("0c2431")
var gold := Color("f7c575")
var muted := Color("acc1c3")
var red := Color("ff8264")
var font := ThemeDB.fallback_font

func write(p: Vector2, text: String, pt := 17, tint := Color("f9ead0"), width := -1) -> void:
	draw_string(font,p,text,HORIZONTAL_ALIGNMENT_LEFT,width,pt,tint)

func locate(pos: Vector2) -> Vector2:
	return Vector2(334,321)+pos*5.28

func _draw() -> void:
	var soc = world.society
	var canvas := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO,canvas),Color("06152293"))
	draw_set_transform((canvas-Vector2(1330,622))*.5)
	draw_rect(Rect2(0,0,1330,622),sea)
	draw_rect(Rect2(0,0,1330,622),Color("997e57"),false,1.)
	var center := locate(Vector2.ZERO)
	for i in 5:
		draw_arc(center,252+i*4,0,TAU,128,Color("225264"),1.5,true)
	draw_circle(center,253,Color("233e40"))
	for i in range(-40,41,10):
		var edge := sqrt(48*48-i*i)
		draw_line(locate(Vector2(i,-edge)),locate(Vector2(i,edge)),Color("ffffff0b"))
		draw_line(locate(Vector2(-edge,i)),locate(Vector2(edge,i)),Color("ffffff0b"))
	for reg in soc.regions:
		var tint: Color = reg.color
		var p := locate(reg.center)
		if reg.established:
			draw_circle(p,reg.territory*5.28,Color(tint,.19))
			draw_arc(p,reg.territory*5.28,0,TAU,75,tint,1.5,true)
		if reg.enemy >= 0:
			draw_dashed_line(p,locate(soc.regions[reg.enemy].center),red,3.,9.)
	for tree in world.trees:
		draw_circle(locate(tree),5,Color("67a57e"))
	for pool in world.hazards:
		draw_circle(locate(pool),20,red if world.flooding else Color("397987"))
	for fire in world.fires:
		draw_circle(locate(fire),13,Color("f36a29"))
	for a in world.agents:
		var p := locate(a.pos)
		if a.migration_target is Vector2:
			draw_line(p,locate(a.migration_target),Color("ffc3628c"),1.8)
			draw_circle(p,4,gold)
		else:
			draw_circle(p,3,ink)
	for reg in soc.regions:
		var p := locate(reg.center)
		var title: String = reg.country if reg.country != "" else reg.name
		var w := font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
		draw_rect(Rect2(p.x-w/2-7,p.y-14,w+14,27),sea)
		write(p+Vector2(-w/2,5),title,16,reg.color)
	write(Vector2(28,33),"B H U L O K A    /    "+world.tradition.yuga.to_upper()+"  YUGA",17,gold)
	write(Vector2(31,601),"Gold paths   Migration       Red lines   War       Rings   Territory",15,muted)
	write(Vector2(640,52),"Peoples of the first island",29)
	write(Vector2(640,87),"Migrations  %d      Wars  %d      War deaths  %d      Treaties  %d" % [soc.migrations,soc.wars,soc.casualties,soc.treaties],17,gold)
	for i in soc.regions.size():
		var reg: Dictionary = soc.regions[i]
		var y: int = 112+i*96
		draw_line(Vector2(640,y),Vector2(1288,y),Color("3c5660"))
		draw_circle(Vector2(648,y+26),6,reg.color)
		var country: String = reg.country if reg.country != "" else "Unclaimed"
		write(Vector2(667,y+32),"%s   /   %s" % [reg.name,country],20,ink,420)
		write(Vector2(1100,y+32),"%s residents" % reg.population,17,muted)
		write(Vector2(667,y+60),"%s   ·   %s" % [reg.language,reg.culture],16,reg.color,420)
		var status := "War with "+str(soc.regions[reg.enemy].name) if reg.enemy >= 0 else ("Drought" if reg.drought else "At peace")
		write(Vector2(1100,y+60),status,16,red if reg.enemy >= 0 or reg.drought else muted)
		if reg.has("words"):
			write(Vector2(667,y+83),"Water   %s      Fruit   %s      Fire   %s      Peace   %s" % [reg.words.water,reg.words.fruit,reg.words.fire,reg.words.peace],14,muted,595)
	write(Vector2(640,529),"Latest event",16,gold)
	write(Vector2(640,557),world.events.front(),16,ink,642)
	write(Vector2(640,602),"M   Close map      Space   Pause      F   Speed",15,muted)

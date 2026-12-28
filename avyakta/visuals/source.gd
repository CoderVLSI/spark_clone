extends Control
## Modal field notebook. Drawing uses a fixed design size matching the other panels.
const PAPER := Color("09202efd")
const GOLD := Color("ffd083")
const INK := Color("fff5dc")
const MINT := Color("85e7ca")
const DIM := Color("b2cfd4")
const ACTIONS := ["heal","teach","resurrect","manifest","reveal","veil"]
const TITLES := ["Restore health and feed","Teach self-inquiry","Grant one resurrection","Manifest a lotus of fruit","Reveal the island’s fruit trees","Change your identity"]
var resident := {}
var message := ""
var before := {}
var font := ThemeDB.fallback_font

func open(scene) -> void:
	before = {"hud":scene.hud.visible,"process":scene.island.process_mode}
	scene.hud.show()
	scene.island.process_mode = Node.PROCESS_MODE_DISABLED
	if scene.world.avatar.active:
		resident = scene.world.avatar.nearby(scene.world)
	else:
		if scene.selected<0: scene.follow(0)
		resident = scene.world.agents[scene.selected]
	message = ""
	show()
	queue_redraw()

func handle(scene,e:InputEvent) -> void:
	if not e is InputEventKey or not e.pressed or e.echo: return
	if e.keycode in [KEY_ESCAPE,KEY_O]:
		hide()
		scene.hud.visible = before.hud
		scene.island.process_mode = before.process
		scene.island.sync(scene.world,1.)
		resident = {}
	elif e.keycode>=KEY_1 and e.keycode<=KEY_6:
		message = scene.world.gifts.intervene(scene.world,resident,ACTIONS[e.keycode-KEY_1])
	elif not scene.world.avatar.active and e.keycode in [KEY_RIGHT,KEY_LEFT]:
		scene.follow(posmod(scene.selected+(1 if e.keycode==KEY_RIGHT else -1),scene.world.agents.size()))
		resident = scene.world.agents[scene.selected]
		message = ""
	queue_redraw()

func line(x:int,y:int,text:String,pt:int,tint:Color,width:int) -> void:
	draw_string(font,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_LEFT,width,pt,tint)

func _draw() -> void:
	var w = get_parent().get_parent().world
	var g = w.gifts
	var land = w.geology
	draw_rect(Rect2(Vector2.ZERO,size),Color("03121add"))
	draw_set_transform((size-Vector2(1440,810))*.5)
	draw_rect(Rect2(68,52,1304,706),PAPER)
	draw_rect(Rect2(68,52,1304,3),GOLD)
	line(110,115,"THE SOURCE     /     " + ("Traveller" if g.anonymous else "Revealed avatar"),27,GOLD,900)
	line(1052,112,"Time paused     ·     O / Esc   Close",17,DIM,300)
	draw_line(Vector2(110,139),Vector2(1330,139),Color("335362"))
	line(110,185,"Intervene",25,INK,460)
	for i in TITLES.size():
		var y := 211+i*49
		draw_rect(Rect2(110,y,34,34),Color("19434b"))
		line(122,y+24,str(i+1),18,GOLD,35)
		line(160,y+24,TITLES[i],18,INK,375)
	line(110,546,"Resurrections  %d     ·     Fruit shared  %d"%[g.returns,g.offerings],16,MINT,440)
	draw_multiline_string(font,Vector2(110,595),message if message else "Press a number to act. A blessing returns the same person at the shrine on their next death.",HORIZONTAL_ALIGNMENT_LEFT,402,18,5,GOLD)
	draw_line(Vector2(537,169),Vector2(537,691),Color("335362"))
	if resident.is_empty():
		line(574,185,"Move within four metres of a resident.",20,INK,730)
	else:
		var a := resident
		var suffix := "   ·   Blessed" if g.vows.get(a.id)==a.life else ""
		line(574,185,"%s     /     Life %d     ·     %s%s"%[a.name,a.life,w.society.regions[a.region].name,suffix],23,INK,740)
		draw_multiline_string(font,Vector2(574,222),w.minds.describe(a),HORIZONTAL_ALIGNMENT_LEFT,750,17,5,MINT)
		draw_multiline_string(font,Vector2(574,350),w.civilization.describe(a),HORIZONTAL_ALIGNMENT_LEFT,750,17,4,INK)
	line(574,464,"Settlements and traditions",22,GOLD,748)
	var lines:Array = w.civilization.summary(w)
	for i in lines.size(): line(574,501+32*i,lines[i],17,INK,750)
	line(574,644,"%d cones    /    %d faults    /    %d streams    /    %d flood departures"%[land.cones.size(),land.rifts.size(),land.channels.size(),land.departures],17,MINT,755)
	line(574,700,"Your nearest neighbour" if w.avatar.active else "←   →     Change resident",16,DIM,640)

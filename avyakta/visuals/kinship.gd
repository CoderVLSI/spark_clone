extends Control
## Inspect biological, cultural and reincarnation paths without unpausing.
const PAGE := Vector2(1440,810)
const IVORY := Color("fff0d4")
const MUTED := Color("b3cbd0")
const GOLD := Color("ffd383")
const JADE := Color("6ee0ca")
const ROSE := Color("ffa290")
const PANEL := Color("113442")
var font := ThemeDB.fallback_font
var world
var active := ""
var trail := []
var hits := {}
var offset := 0

func open_record(key: String, remember := true) -> void:
	if not world.lineage.records.has(key): return
	if remember and active != key and active != "":
		trail.append(active)
		if trail.size()>100: trail.pop_front()
	active = key
	offset = 0
	queue_redraw()

func paint(p:Vector2, text:String, size_pt:=18, color:=IVORY, width:=-1) -> void:
	draw_string(font,p,text,HORIZONTAL_ALIGNMENT_LEFT,width,size_pt,color)

func node(pos:Vector2, key:String, caption:String, tint:Color) -> void:
	var box := Rect2(pos-Vector2(132,43),Vector2(264,86))
	var exists: bool = world.lineage.records.has(key)
	draw_rect(box,PANEL if exists else Color("102832"))
	if exists:
		hits[box] = key
		draw_rect(box,tint,false,1.5)
	paint(box.position+Vector2(17,26),caption,15,tint if exists else MUTED)
	if exists:
		var r: Dictionary = world.lineage.records[key]
		paint(box.position+Vector2(17,60),"%s   ·   Life %d" % [r.name,r.life],21)
	else:
		paint(box.position+Vector2(17,59),"No record",17,MUTED)

func _draw() -> void:
	if world == null or not world.lineage.records.has(active): return
	var s := minf(size.x/PAGE.x,size.y/PAGE.y)
	draw_rect(Rect2(Vector2.ZERO,size),Color("041420dd"))
	draw_set_transform((size-PAGE*s)*.5,0,Vector2.ONE*s)
	draw_rect(Rect2(38,34,1364,742),Color("091f2c"))
	hits.clear()
	var r: Dictionary = world.lineage.records[active]
	var id := int(active.get_slice(":",0))
	var suffix := "Living" if not r.has("died") else "Died of %s at %.0f s" % [r.cause,r.died]
	paint(Vector2(81,81),"A V Y A K T A      /      L I F E   A R C H I V E",15,GOLD)
	paint(Vector2(81,127),"%s   ·   Life %d" % [r.name,r.life],34)
	paint(Vector2(395,123),suffix,18,MUTED)
	paint(Vector2(943,116),"Simulation paused     /     %d recorded lives" % world.lineage.records.size(),18,GOLD)
	var core := Vector2(478,377)
	var anchors := [Vector2(292,226),Vector2(657,226),Vector2(198,535),Vector2(758,535)]
	for i in 4:
		draw_line(core,anchors[i],Color(JADE if i<2 else GOLD,.62),2,true)
	draw_line(core,Vector2(478,535),ROSE,2,true)
	for i in 2:
		node(anchors[i],r.parents[i] if i<r.parents.size() else "","PARENT %d"%(i+1),JADE)
	node(anchors[2],"%d:%d"%[id,r.life-1],"PREVIOUS LIFE",GOLD)
	node(anchors[3],"%d:%d"%[id,r.life+1],"NEXT LIFE",GOLD)
	node(Vector2(478,535),r.get("teacher",""),"STORYTELLER",ROSE)
	node(core,active,"FOCUS",IVORY)
	draw_line(Vector2(906,166),Vector2(906,692),Color("365561"),1)
	paint(Vector2(946,198),"Children   ·   %d" % r.children.size(),23,JADE)
	for i in range(offset,mini(offset+5,r.children.size())):
		var key: String = r.children[i]
		var child: Dictionary = world.lineage.records[key]
		var box := Rect2(946,221+(i-offset)*51,412,43)
		hits[box] = key
		draw_rect(box,PANEL)
		paint(box.position+Vector2(16,29),"%s  ·  Life %d   /   %s" % [child.name,child.life,"Past" if child.has("died") else "Living"],17)
	if r.children.is_empty(): paint(Vector2(946,250),"No children recorded",18,MUTED)
	if r.children.size()>5: paint(Vector2(946,500),"Wheel to see more children",16,MUTED)
	paint(Vector2(946,545),"Inherited traits",21,JADE)
	for i in 2:
		var trait_name := "vigor" if i==0 else "perception"
		var fraction: float = r.genes[trait_name]
		var y := 583+i*47
		paint(Vector2(946,y),trait_name.capitalize(),17,IVORY)
		draw_rect(Rect2(1072,y-11,203,9),Color("30505a"))
		draw_rect(Rect2(1072,y-11,203*fraction,9),JADE)
		paint(Vector2(1292,y),"%.0f%%"%(100*fraction),17)
	var tale: int = r.get("tale",-1)
	var story: String = world.tradition.TITLES[tale].capitalize() if tale>=0 else "Unknown"
	paint(Vector2(84,638),"Creation story    /    "+story,21,ROSE)
	paint(Vector2(84,675),"Learned from a teller" if r.has("teacher") else "No teacher recorded for this life",17,MUTED)
	paint(Vector2(84,740),"Click a person to trace a connection.      Backspace   Return      Tab   Next resident      K or Esc   Close",18,GOLD)

func navigate(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_BACKSPACE and not trail.is_empty():
			open_record(trail.pop_back(),false)
		if e.keycode == KEY_TAB:
			var id: int = (int(active.get_slice(":",0))+1)%world.agents.size()
			open_record("%d:%d"%[id,world.agents[id].life])
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT:
			var s := minf(size.x/PAGE.x,size.y/PAGE.y)
			var point: Vector2 = (e.position-(size-PAGE*s)*.5)/s
			for box in hits:
				if box.has_point(point):
					open_record(hits[box])
					break
		elif e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			offset = clampi(offset+(1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1),0,maxi(0,world.lineage.records[active].children.size()-5))
			queue_redraw()

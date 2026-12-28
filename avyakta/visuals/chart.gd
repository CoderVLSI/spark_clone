extends Control
## Regional navigation overlay. The relief uses the same seeded height field
## as Bhūloka. Only the route and current society data change while flying.
const PAGE := Vector2(1440,810)
const MAP := Rect2(64,104,608,608)
const NIGHT := Color("081f2c")
const PANEL := Color("102e3b")
const MUTED := Color("abc9c9")
const INK := Color("fff2da")
const GOLD := Color("ffcb79")
const JADE := Color("6ae7ce")
const RULE := Color("355460")
const COMPASS := ["N","NE","E","SE","S","SW","W","NW"]
var _font := ThemeDB.fallback_font
var _relief: ImageTexture
var _points: Array[Vector2] = []
var _half := 8000.
var _here := Vector2.ZERO
var _yaw := 0.
var _selected := 0
var _visited := []
var _flying := false
var _regions := []
var sailing := false
var travel := {}
var journal := false
var stories := {}

func setup(terrain) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_half = terrain.HALF
	_points.assign(terrain.sites)
	if not _relief:
		_relief = _bake(terrain)

func _bake(terrain) -> ImageTexture:
	const N := 384
	var step := 2.*_half/N
	var image := Image.create(N,N,false,Image.FORMAT_RGB8)
	var previous := PackedFloat32Array()
	previous.resize(N)
	for y in N:
		var left := 0.
		for x in N:
			var p := (Vector2(x,y)+Vector2(.5,.5))*step-Vector2.ONE*_half
			var h:float = terrain.floor_at(p)
			var above := previous[x] if y>0 else h
			if x==0: left = h
			var color:Color = terrain.biome(p,h)
			if h<0.:
				color = Color("246277").lerp(Color("082a45"),smoothstep(0.,350.,-terrain.altitude(p)))
				if left>=0 or above>=0: color = Color("91c7bc")
			else:
				var shade := clampf((2.*h-left-above)/step,-1.,1.)
				color = color.lerp(Color("3b6662"),.21).darkened(.1)
				if shade>0: color = color.lerp(Color("fff1cd"),.34*shade)
				else: color = color.darkened(-.36*shade)
				if left<0 or above<0: color = Color("e4cc93")
			image.set_pixel(x,y,color)
			previous[x] = h
			left = h
	return ImageTexture.create_from_image(image)

func update_chart(world,p:Vector2,yaw:float,selected:int,visited:Array,flying:bool) -> void:
	_here = p
	_yaw = yaw
	_selected = selected
	_visited = visited
	_flying = flying
	_regions = world.society.regions
	queue_redraw()

func _text(x:float,y:float,s:String,pt:=17,tint:=INK,width:=-1,align:=HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(_font,Vector2(x,y),s,align,width,pt,tint)

func _pos(p:Vector2) -> Vector2:
	return MAP.get_center()+p*(MAP.size.x/(2.*_half))

func _name(i:int) -> String:
	if i==0: return "Home island"
	if i==5: return "Mandakini"
	return _regions[i-1].name

func _range(delta:Vector2) -> String:
	if delta.length()<1000.: return "%d m"%roundi(delta.length())
	return "%.2f km"%(delta.length()/1000.)

func _heading(delta:Vector2) -> String:
	if delta.length()<1.: return "Here"
	var degrees := posmod(roundi(rad_to_deg(atan2(delta.x,-delta.y))),360)
	return "%03d°   %s"%[degrees,COMPASS[roundi(degrees/45.)%8]]

func _cartography() -> void:
	draw_texture_rect(_relief,MAP,false)
	for i in range(1,8):
		var offset := MAP.size.x*i/8.
		draw_line(MAP.position+Vector2(offset,0),MAP.position+Vector2(offset,MAP.size.y),Color(INK,.12))
		draw_line(MAP.position+Vector2(0,offset),MAP.position+Vector2(MAP.size.x,offset),Color(INK,.12))
	draw_rect(MAP,Color(GOLD,.72),false,1.)
	# North-up rose and a two-kilometre scale.
	var c := MAP.position+Vector2(42,52)
	draw_circle(c,31,Color(NIGHT,.76))
	draw_arc(c,30,0,TAU,48,Color(GOLD,.65),1.,true)
	for i in 8:
		var d := Vector2.UP.rotated(i*TAU/8.)
		var w := d.orthogonal()*4.
		var tip := c+d*(23. if i%2==0 else 11.)
		draw_colored_polygon(PackedVector2Array([c-w,tip,c+w]),GOLD if i==0 else Color(INK,.67))
	draw_circle(c,4,NIGHT)
	_text(c.x-15,c.y-35,"N",15,GOLD,30,HORIZONTAL_ALIGNMENT_CENTER)
	draw_rect(Rect2(80,662,154,34),Color(NIGHT,.82))
	draw_rect(Rect2(91,676,76,6),INK)
	draw_rect(Rect2(92,677,37,4),NIGHT)
	_text(180,684,"2 km",15)
	var me := _pos(_here)
	var end := _pos(_points[_selected])
	if me.distance_to(end)>28.:
		draw_line(me,end,Color(NIGHT,.73),5.,true)
		draw_dashed_line(me,end,GOLD,2.,8.,true)
	for i in _points.size():
		var point := _pos(_points[i])
		var selected := i==_selected
		var tint := GOLD if selected else (JADE if i in _visited else INK)
		var width := _font.get_string_size(_name(i),HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+20.
		var left := point.x+18. if point.x>=MAP.get_center().x else point.x-width-18.
		var top := point.y-15.
		if absf(me.y-point.y)<22. and me.x>left-12. and me.x<left+width+12.:
			top += 35. if me.y<=point.y else -35.
		var rect := Rect2(left,top,width,30.)
		draw_rect(rect,Color(NIGHT,.93))
		if selected: draw_rect(rect,GOLD,false,1.)
		_text(left+10,top+21,_name(i),16,tint)
		draw_circle(point,14,NIGHT)
		draw_arc(point,12,0,TAU,36,tint,2.,true)
		if selected: draw_arc(point,18,0,TAU,42,GOLD,1.5,true)
		if me.distance_to(point)>24.:
			_text(point.x-11,point.y+5,str(i+1),14,tint,22,HORIZONTAL_ALIGNMENT_CENTER)
	var look := Vector2.UP.rotated(-_yaw)
	var arrow := PackedVector2Array([me+look*16,me+look.rotated(2.35)*12,me-look*4,me+look.rotated(-2.35)*12])
	draw_circle(me,12,NIGHT)
	draw_colored_polygon(arrow,JADE)
	arrow.append(arrow[0])
	draw_polyline(arrow,NIGHT,1.4,true)

func _draw() -> void:
	if not _relief or _regions.is_empty(): return
	var s := minf(size.x/PAGE.x,size.y/PAGE.y)
	draw_rect(Rect2(Vector2.ZERO,size),NIGHT)
	draw_set_transform((size-PAGE*s)*.5,0.,Vector2.ONE*s)
	draw_rect(Rect2(30,23,1380,764),Color(GOLD,.55),false,1.)
	_text(64,71,"Bhūloka",32)
	_text(235,69,"R E G I O N A L    C H A R T",16,GOLD)
	_text(510,69,"16 × 16 km",17,MUTED,162,HORIZONTAL_ALIGNMENT_RIGHT)
	_cartography()
	_text(726,68,"SAILING" if sailing else ("IN FLIGHT" if _flying else "ON FOOT"),16,JADE)
	_text(890,68,"%.2f km %s      %.2f km %s"%[absf(_here.x)*.001,"E" if _here.x>=0 else "W",absf(_here.y)*.001,"S" if _here.y>=0 else "N"],17,INK,480,HORIZONTAL_ALIGNMENT_RIGHT)
	var delta := _points[_selected]-_here
	draw_rect(Rect2(720,104,654,172),PANEL)
	draw_rect(Rect2(720,104,4,172),GOLD)
	_text(744,138,"DESTINATION",14,GOLD)
	_text(744,180,_name(_selected),29)
	_text(1024,138,"DISTANCE",14,MUTED)
	_text(1024,180,_range(delta),24)
	_text(1200,138,"BEARING",14,MUTED)
	_text(1200,180,_heading(delta),24)
	draw_line(Vector2(744,202),Vector2(1350,202),RULE)
	var caption := "Home   ·   R near a resident to retell a collected story"
	if _selected==5: caption = "River crossing   ·   Temple, cave and fort"
	elif _selected>0:
		var r:Dictionary = _regions[_selected-1]
		caption = "%s    ·    %s    ·    %s"%[r.country if r.country else r.name,r.culture,r.language]
	_text(744,247,caption,18,JADE,605)
	if journal:
		_text(740,318,"CREATION STORIES    /    %d OF 4"%stories.size(),16,GOLD)
		var entry:String = stories.get(_selected,"")
		if entry.is_empty():
			entry = "No story collected here.\nChoose a station with 2–5, fly with X and walk to its central lamp. Press T on the platform to record a resident’s creation story."
		var parts := entry.split("\n",true,1)
		_text(740,381,parts[0],22,JADE,610)
		draw_multiline_string(_font,Vector2(740,438),parts[1],HORIZONTAL_ALIGNMENT_LEFT,598,22,-1,INK)
		_text(740,677,"The journal preserves the version you first heard.",17,MUTED)
		_text(64,756,"J   Return to waypoints",17,GOLD)
		_text(726,756,"2–5   Read entry       Tab   Cycle       X   Fly and land       M   Close",17,GOLD)
		return
	var title := "WAYPOINTS"
	var parcel:Dictionary = travel.get("parcel",{})
	if not parcel.is_empty(): title = "FRUIT   /   %s to %s"%[_name(parcel.source),_name(parcel.target)]
	_text(730,318,title,15,GOLD if not parcel.is_empty() else MUTED)
	_text(1150,318,"VISITED",15,MUTED)
	_text(1234,318,"DISTANCE",15,MUTED,116,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in _points.size():
		var y := 335+i*63
		var active := i==_selected
		if active: draw_rect(Rect2(720,y,654,60),Color("234650"))
		draw_rect(Rect2(741,y+14,34,32),GOLD if active else PANEL)
		_text(741,y+36,str(i+1),17,NIGHT if active else INK,34,HORIZONTAL_ALIGNMENT_CENTER)
		_text(795,y+37,_name(i),20,GOLD if active else INK)
		draw_arc(Vector2(1184,y+30),7,0,TAU,24,JADE if i in _visited else RULE,2.,true)
		if i in _visited: draw_circle(Vector2(1184,y+30),4,JADE)
		_text(1220,y+37,_range(_points[i]-_here),18,GOLD if active else INK,130,HORIZONTAL_ALIGNMENT_RIGHT)
		draw_line(Vector2(720,y+61),Vector2(1374,y+61),RULE)
	_text(64,756,"J   Story journal       ·       Teal arrow   Your position",16,MUTED)
	_text(726,756,"1–6   Select        Tab   Cycle        X   Fly and land        M   Close",17,GOLD)

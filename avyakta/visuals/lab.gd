extends Control
## Read-only view of the trial. No clock, sampling, or random calls live here.
var world
var samples: Array = []
var message: String = ""

const PAGE := Vector2(1440, 810)
const WINDOW := 180.0
const INK := Color("fff1d5")
const GOLD := Color("ffca79")
const AQUA := Color("64e0cb")
const CORAL := Color("ff9575")
const MUTED := Color("afc9c9")
const RULE := Color("33505a")
const PANEL := Color("102d39")
const NIGHT := Color("091f2c")
const CAUSES := ["age", "hunger", "fire", "flood", "war"]
const METRICS := ["rebirths", "shares", "harvests", "hunts", "migrations", "tales"]
const ARMS := ["Baseline · sharing", "Recall + sharing", "Neither", "Recall only"]
var font := ThemeDB.fallback_font

func _write(x: float, y: float, label: String, pt := 16, color := INK, width := -1, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(font, Vector2(x,y), label, align, width, pt, color)

func _rule(y: float, left := 66, right := 1374) -> void:
	draw_line(Vector2(left,y), Vector2(right,y), RULE)

func _arm() -> int:
	return (1 if world.allow_sharing else 3) + int(world.recall_sites)

func _window() -> Array:
	# Slice once for all series. Preserve real time when samples are missing.
	if samples.is_empty():
		return []
	var cut := float(samples.back().second) - WINDOW
	var first := samples.size() - 1
	while first > 0 and samples[first-1].second >= cut:
		first -= 1
	return samples.slice(first)

func _trace(rows: Array, key: String, rect: Rect2, tint: Color, unit_range: bool) -> void:
	if rows.is_empty():
		return
	var low := 0.0 if unit_range else float(rows.front()[key])
	var high := 1.0
	if not unit_range:
		high = low
		for row in rows:
			low = minf(low, row[key])
			high = maxf(high, row[key])
		high = maxf(high,low+1)
	var end := float(rows.back().second)
	var points := PackedVector2Array()
	for row in rows:
		var x := (float(row.second) - end) / WINDOW
		var y := clampf((float(row[key])-low)/(high-low), 0, 1)
		points.append(rect.end + Vector2(x*rect.size.x, -y*rect.size.y))
	if points.size() > 1:
		draw_polyline(points, tint, 3 if unit_range else 2, true)
	var last := points[points.size()-1]
	draw_circle(last, 5 if unit_range else 3, tint, true, -1, true)
	if unit_range:
		draw_circle(last, 9, Color(tint,.35), false, 1.5, true)

func _plot(rows: Array) -> void:
	_write(70,161,"Food security",25)
	_write(552,159,"Last 180 simulated seconds",16,MUTED,324,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 2:
		var col := AQUA if i==0 else CORAL
		var key := "mean_hunger" if i==0 else "starving_fraction"
		var label := "Mean hunger" if i==0 else "Near starvation"
		var x := 75 + 351*i
		draw_circle(Vector2(x,203),5,col)
		_write(x+16,209,label,17,INK)
		if i == 1:
			_write(x+158,209,"(hunger ≥0.92)",15,MUTED)
		var value := "—" if rows.is_empty() else "%.1f%%" % (100*rows.back()[key])
		_write(x+(140 if i==0 else 290),211,value,24,col,108,HORIZONTAL_ALIGNMENT_RIGHT)
	var graph := Rect2(130,247,722,187)
	for i in 5:
		var y := graph.end.y - graph.size.y*i/4
		_write(62,y+5,"%d%%" % (25*i),14,MUTED,54,HORIZONTAL_ALIGNMENT_RIGHT)
		_rule(y,130,852)
	for i in 7:
		var x := 130+722.0*i/6
		_write(x-35,462,"Now" if i==6 else "−%ds" % ((6-i)*30),14,MUTED,70,HORIZONTAL_ALIGNMENT_CENTER)
		draw_line(Vector2(x,247),Vector2(x,434),Color(RULE,.45))
	if rows.is_empty():
		_write(220,331,"Waiting for the first sample",18,MUTED,530,HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_trace(rows,"mean_hunger",graph,AQUA,true)
		_trace(rows,"starving_fraction",graph,CORAL,true)

func _deaths(latest: Dictionary) -> void:
	_write(947,161,"Deaths by cause",24)
	var total := 0
	for cause in CAUSES:
		total += int(latest.get(cause,0))
	_write(1170,159,"%d total" % total,17,GOLD,199,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in CAUSES.size():
		var cause: String = CAUSES[i]
		var amount := int(latest.get(cause,0))
		var y := 201 + 31*i
		var fraction := float(amount)/maxi(1,total)
		_write(948,y+5,cause.capitalize(),16,INK)
		draw_rect(Rect2(1034,y-4,239,8),RULE)
		draw_rect(Rect2(1034,y-4,239*fraction,8),CORAL if cause=="hunger" else GOLD)
		_write(1282,y+5,str(amount),17,INK,86,HORIZONTAL_ALIGNMENT_RIGHT)

func _conditions(latest: Dictionary) -> void:
	_rule(351,947,1368)
	_write(947,390,"Experimental arm",22)
	_write(1200,389,"Active   %d" % _arm(),16,GOLD,168,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 4:
		var x := 947+(i%2)*215
		var y := 410+floori(i/2.0)*50
		var active := i+1 == _arm()
		draw_rect(Rect2(x,y,206,42),GOLD if active else PANEL)
		_write(x+12,y+27,"%d   %s" % [i+1,ARMS[i]],16,NIGHT if active else MUTED)
	_write(947,536,"Recall retains known tree sites at rebirth.",16,MUTED)
	_write(947,574,"Births with recall",17,INK)
	_write(1200,574,str(latest.get("recalled_births",world.recalled_births)),22,AQUA,168,HORIZONTAL_ALIGNMENT_RIGHT)
	_write(947,609,"Food shared",17,INK)
	_write(1200,609,str(latest.get("shares",world.shares)),22,AQUA,168,HORIZONTAL_ALIGNMENT_RIGHT)

func _counts(rows: Array) -> void:
	_rule(484,70,876)
	_write(70,518,"Latest counts",20)
	_write(434,517,"Each line uses its own scale",15,MUTED,442,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in METRICS.size():
		var x := 70+i*138
		var key: String = METRICS[i]
		var label := "—" if rows.is_empty() else str(rows.back()[key])
		_write(x,550,"Tale carriers" if key=="tales" else key.capitalize(),16,MUTED)
		_write(x,582,label,23,INK)
		var rect := Rect2(x,594,109,22)
		draw_line(Vector2(x,616),rect.end,RULE)
		_trace(rows,key,rect,AQUA if i%2 else GOLD,false)

func _key(x: float, y: float, key: String, hint: String) -> void:
	var w := maxf(29, font.get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+20)
	draw_rect(Rect2(x,y-21,w,28),Color("234752"))
	_write(x,y,key,15,GOLD,int(w),HORIZONTAL_ALIGNMENT_CENTER)
	_write(x+w+9,y,hint,16,INK)

func _draw() -> void:
	if world == null:
		return
	var canvas := size if size.x>0 and size.y>0 else get_viewport_rect().size
	var k := minf(canvas.x/PAGE.x,canvas.y/PAGE.y)
	draw_rect(Rect2(Vector2.ZERO,canvas),Color("061522c4"))
	draw_set_transform((canvas-PAGE*k)*.5,0,Vector2.ONE*k)
	draw_rect(Rect2(32,24,1376,762),NIGHT)
	draw_rect(Rect2(32,24,1376,762),Color("977c53"),false,1)
	var center := Vector2(96,75)
	draw_circle(center,30,Color(GOLD,.08))
	for i in 3:
		draw_arc(center,10+i*8,0,TAU,60,Color(GOLD,.64),1,true)
		draw_circle(center+Vector2.from_angle(2.4*i-.7)*(10+i*8),3,GOLD)
	draw_circle(center,4,GOLD)
	_write(147,64,"A V Y A K T A     /     F I E L D   L A B",14,GOLD)
	_write(145,100,"Island observatory",30)
	var t := int(world.elapsed)
	_write(563,84,"Seed   %d" % world.research_seed,19)
	_write(797,84,"Simulation   %02d:%02d" % [floori(t/60.), t%60],19)
	_write(1023,84,"Recall   %s      Sharing   %s" % ["On" if world.recall_sites else "Off","On" if world.allow_sharing else "Off"],18,AQUA,346,HORIZONTAL_ALIGNMENT_RIGHT)
	_rule(120)
	draw_line(Vector2(911,144),Vector2(911,618),RULE)
	var rows := _window()
	_plot(rows)
	_counts(rows)
	# Use the same completed second for every count even between samples.
	var latest: Dictionary = world.deaths if rows.is_empty() else rows.back()
	_deaths(latest)
	_conditions(latest)
	draw_rect(Rect2(65,640,1309,43),PANEL)
	_write(80,668,message if message else "Choose an arm, then press Enter to start a fresh trial with this seed.",17,GOLD,1276)
	_key(66,722,"1–4","Choose arm")
	_key(285,722,"Enter","Fresh trial at same seed")
	_key(610,722,"N","Next seed")
	_key(810,722,"B","Back to saved home world")
	_key(66,762,"L","Close")
	_key(285,762,"Space","Pause")
	_key(610,762,"F","Speed")
	_key(810,762,"E","Export")

extends Control
## Four independent fixed-step worlds. Home is never a member of the cohort.
const World = preload("res://sim/world.gd")
const Minds = preload("res://sim/minds.gd")
const NAMES := ["Dāma, Vyāla, Kaṭa","Bhīma, Bhāsa, Dṛḍha","Ordinary residents","Associative learners"]
const CSV := ["arm","second","attachment","fear","shares","reflections","rebirths","asleep","dreams","awakenings","predictions","hunger_mae","persistence_mae"]
const CHARTS := ["attachment","fear","shares","reflections","rebirths","asleep"]
const PAGE := Vector2(1440.,810.)
const NIGHT := Color("071c29")
const PANEL := Color("0f303f")
const RULE := Color("315362")
const INK := Color("fff3da")
const MIST := Color("adc7ca")
const TINT := [Color("ffb271"),Color("80e2ca"),Color("e99fbb"),Color("a8bfff")]
var font := ThemeDB.fallback_font
var worlds := []
var rows := []
var second := 0
var ticks := 0
var number := 108
var paused := false
var speed := 1
var slot := 0
var choice := 2
var chart := 0
var carry := 0.
var message := ""
var prior := {}

func open(scene) -> void:
	prior = {"mode":scene.island.process_mode,"hud":scene.hud.visible,"mouse":Input.mouse_mode}
	scene.hud.show()
	scene.island.process_mode = Node.PROCESS_MODE_DISABLED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if worlds.is_empty(): restart(scene.world.research_seed)
	show()
	queue_redraw()

func close(scene) -> void:
	hide()
	scene.hud.visible = prior.hud
	scene.island.process_mode = prior.mode
	Input.mouse_mode = prior.mouse

func restart(value:int) -> void:
	number = value
	worlds.clear()
	rows.clear()
	second = 0
	ticks = 0
	carry = 0.
	paused = false
	message = ""
	for i in 4:
		var w := World.new()
		w.setup(number)
		w.configure("scripted")
		w.minds.arm = i
		w.minds.enabled = true
		w.minds.setup(w)
		worlds.append(w)
	_record()
	queue_redraw()

func _record() -> void:
	for w in worlds: rows.append(w.minds.metrics(w))
	# Keep one hour of one-second samples in memory.
	if rows.size()>14400: rows = rows.slice(4)

func step() -> void:
	for w in worlds: w.advance(.1)
	ticks += 1
	if ticks%10==0:
		second = ticks/10
		_record()
		queue_redraw()

func advance(delta:float) -> void:
	if paused or worlds.is_empty(): return
	# Bound catch-up for slower CPUs without skipping any simulation steps.
	carry = minf(.4,carry+minf(.2,delta)*speed)
	while carry+.000001>=.1:
		carry -= .1
		step()

func handle(scene,e:InputEvent) -> void:
	if not e is InputEventKey or not e.pressed or e.echo: return
	match e.keycode:
		KEY_ESCAPE,KEY_U: close(scene)
		KEY_1,KEY_2,KEY_3,KEY_4: choice = e.keycode-KEY_1
		KEY_SPACE: paused = not paused
		KEY_R,KEY_N: restart(number+int(e.keycode==KEY_N))
		KEY_F: speed = 1 if speed==8 else speed*2
		KEY_LEFT,KEY_RIGHT: slot = posmod(slot+(-1 if e.keycode==KEY_LEFT else 1),worlds[0].agents.size())
		KEY_TAB: chart = (chart+1)%CHARTS.size()
		KEY_E:
			var path := export_csv()
			message = "Saved "+path if path else "Export failed. Check the research directory."
	queue_redraw()

func export_csv() -> String:
	if rows.is_empty(): return ""
	var dir := "user://research"
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))!=OK: return ""
	var path := dir+"/inquiry-%d-%d-%d.csv"%[number,int(Time.get_unix_time_from_system()),Time.get_ticks_usec()]
	var file := FileAccess.open(path,FileAccess.WRITE)
	if not file or not file.store_csv_line(["seed"]+CSV): return ""
	for record in rows:
		var line := PackedStringArray([str(number)])
		for key in CSV:
			var x = record[key]
			line.append("" if x==null else ("%.9f"%x if x is float else str(x)))
		if not file.store_csv_line(line): return ""
	file.flush()
	var success := file.get_error()==OK
	file.close()
	return path if success else ""

func text(x:float,y:float,words:String,pt:=17,col:=INK,width:=-1,align:=HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(font,Vector2(x,y),words,align,width,pt,col)

func _table() -> void:
	draw_rect(Rect2(52,120,1336,252),PANEL)
	var headings := ["Attachment","Fear","Gifts","Inquiries","Rebirths","Asleep","Hunger error","Baseline"]
	text(80,154,"Population",16,MIST)
	for j in headings.size():
		text(324+j*130,154,headings[j],16,MIST,130,HORIZONTAL_ALIGNMENT_CENTER)
	for i in 4:
		var y := 194+i*48
		var record:Dictionary = rows[rows.size()-4+i]
		if i==choice: draw_rect(Rect2(52,y-28,1336,44),Color(TINT[i],.085))
		draw_rect(Rect2(52,y-28,4,44),TINT[i])
		text(80,y,"%d    %s"%[i+1,NAMES[i]],18,TINT[i])
		var cells := ["%.1f%%"%(record.attachment*100.),"%.1f%%"%(record.fear*100.),str(record.shares),
			str(record.reflections),str(record.rebirths),str(record.asleep)]
		for key in ["hunger_mae","persistence_mae"]:
			cells.append("%.3f"%record[key] if record[key]!=null else "—")
		for j in cells.size():
			text(324+j*130,y,cells[j],19,INK,130,HORIZONTAL_ALIGNMENT_CENTER)

func _plot() -> void:
	draw_rect(Rect2(52,394,657,294),PANEL)
	var metric:String = CHARTS[chart]
	var percent := metric in ["attachment","fear"]
	text(78,433,"Gifts" if metric=="shares" else ("Inquiries" if metric=="reflections" else metric.capitalize()),23)
	text(386,431,"Last 120 seconds    /    Tab to change",15,MIST)
	var n := mini(121,rows.size()/4)
	var start := rows.size()-4*n
	var high := .1 if percent else 1.
	for j in range(start,rows.size()): high = maxf(high,rows[j][metric])
	if percent: high = ceilf(high*10.)*.1
	else: high = ceilf(high/4.)*4.
	for j in 5:
		var y := 631-j*41
		draw_line(Vector2(142,y),Vector2(674,y),RULE)
		var label := "%.1f%%"%(high*j*25.) if percent else str(roundi(high*j*.25))
		text(62,y+5,label,15,MIST,68,HORIZONTAL_ALIGNMENT_RIGHT)
	for j in 5:
		text(112+133*j,659,str(second-n+1+roundi(maxi(4,n-1)*j*.25))+"s",14,MIST,60,HORIZONTAL_ALIGNMENT_CENTER)
	for i in 4:
		var points := PackedVector2Array()
		for t in n:
			var value:float = rows[start+t*4+i][metric]
			points.append(Vector2(142.+532.*t/maxi(4,n-1),631.-164.*value/high))
		if n>1: draw_polyline(points,TINT[i],2.3,true)
		draw_circle(points[n-1],4.,TINT[i])

func _resident() -> void:
	draw_rect(Rect2(730,394,658,294),PANEL)
	var w = worlds[choice]
	var a:Dictionary = w.agents[slot]
	var d:Dictionary = w.minds.observation(a)
	text(756,432,"%s    /    Life %d    ·    %s"%[a.name,a.life,d.state],23,TINT[choice])
	text(1200,430,"←   Resident   →",16,MIST)
	var count:int = w.minds.lives[slot].count
	text(756,468,"%s    ·    %s    ·    %d %s"%[Minds.ARMS[choice],a.action.capitalize(),count,"inquiry" if count==1 else "inquiries"],17)
	var values := ["Attachment  %.1f%%"%(100.*d.attachment),"Fear  %.1f%%"%(100.*d.fear)]
	values.append("Wake Δ hunger  %+.1f pp"%(d.hunger_change_after_sleep*100.) if d.hunger_change_after_sleep!=null else "No awakening yet")
	text(756,501,"      ".join(values),16,MIST)
	text(756,541,"Last question",15,TINT[choice])
	text(756,568,d.reflection if d.reflection else "No inquiry in this life.",18,INK,606)
	text(756,608,"Last dream",15,TINT[choice])
	draw_multiline_string(font,Vector2(756,636),d.dream if d.dream else "No dream in this life.",HORIZONTAL_ALIGNMENT_LEFT,606,17,2,INK)

func _draw() -> void:
	if rows.is_empty(): return
	draw_rect(Rect2(Vector2.ZERO,size),NIGHT)
	var k := minf(size.x/PAGE.x,size.y/PAGE.y)
	draw_set_transform((size-PAGE*k)*.5,0.,Vector2.ONE*k)
	text(52,58,"Inquiry    /    Four parallel islands",32)
	text(52,93,"Same seed and fire schedule    ·    100 residents per island    ·    Independent of the home world",17,MIST)
	text(965,57,"Seed %d     ·     %d s     ·     %s"%[number,second,"Paused" if paused else "%d×"%speed],22,TINT[1],420,HORIZONTAL_ALIGNMENT_RIGHT)
	text(52,721,message if message else "Hunger error is one-step mean absolute error. Baseline predicts no change. These measurements describe simulated behavior.",16,MIST)
	text(52,770,"1–4   Population       ← →   Resident       Space   Pause       F   Speed       R   Restart       N   Next seed       E   Export CSV       U / Esc   Return",18,TINT[0])
	_table()
	_plot()
	_resident()

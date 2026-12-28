extends Control
## A read-only view. All arms are projections of the same experiment frame.
var study
var stage
var viewing_stage := false
var paused := false
var speed := 1
var message := ""

const PAGE := Vector2(1440,810)
const NIGHT := Color("081f2c")
const PANEL := Color("102e3b")
const RULE := Color("355460")
const MUTED := Color("abc9c9")
const INK := Color("fff2da")
const GOLD := Color("ffcb79")
const TEAL := Color("6ae7ce")
const ROSE := Color("ff987c")
var font := ThemeDB.fallback_font

func _text(x:float,y:float,s:String,pt:=17,tint:=INK,width:=-1,align:=HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(font,Vector2(x,y),s,align,width,pt,tint)

func _line(x:float,y:float,x2:float,y2:float,tint:=RULE) -> void:
	draw_line(Vector2(x,y),Vector2(x2,y2),tint,1.,true)

# A lotus around an open eye marks the observer's perspective.
func _lotus(c:Vector2) -> void:
	draw_circle(c,36,Color(GOLD,.055))
	draw_arc(c,36,0,TAU,64,Color(GOLD,.4),1,true)
	for i in 12:
		var d := Vector2.from_angle(i*TAU/12.)
		var t := d.orthogonal()
		draw_polyline(PackedVector2Array([c+d*17,c+d*23+t*5,c+d*32,c+d*23-t*5,c+d*17]),GOLD,1.2,true)
	draw_circle(c,19,NIGHT)
	for sign_y in [-1,1]:
		var path := PackedVector2Array()
		for j in 25:
			var angle := j*PI/24
			path.append(c+Vector2(cos(angle)*20,sin(angle)*sign_y*10))
		draw_polyline(path,TEAL,1.6,true)
	draw_circle(c,6,TEAL)
	draw_circle(c,3,NIGHT)

func _key(x:float,y:float,key:String,action:String) -> void:
	var width := maxi(28,ceili(font.get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x)+18)
	draw_rect(Rect2(x,y-21,width,29),Color("20444f"))
	_text(x,y,key,15,GOLD,width,HORIZONTAL_ALIGNMENT_CENTER)
	_text(x+width+9,y,action,16)

const TINT := [GOLD,ROSE,TEAL]
const GRAPH := Rect2(145,260,570,202)
const ROUNDS := 24

func _dot(at:Vector2,index:int,r:float) -> void:
	if index==0:
		draw_rect(Rect2(at-Vector2.ONE*r,Vector2.ONE*2*r),TINT[index])
	elif index==1:
		draw_circle(at,r,TINT[index])
	else:
		draw_colored_polygon(PackedVector2Array([at+Vector2.UP*r,at+Vector2.RIGHT*r,at+Vector2.DOWN*r,at+Vector2.LEFT*r]),TINT[index])

func _trace(series:Array,index:int) -> void:
	var points := PackedVector2Array()
	for i in series.size():
		var p := Vector2((i+1.)/ROUNDS,(1.-clampf(series[i],-1.,1.))*.5)
		points.append(GRAPH.position+GRAPH.size*p)
	if points.size()>1:
		draw_polyline(points,TINT[index],2.8,true)
	for point in points:
		_dot(point,index,3.3)
	if not points.is_empty():
		var last := points[points.size()-1]
		draw_circle(last,10,Color(TINT[index],.21))
		_dot(last,index,5.)

func _chart(frame:Dictionary) -> void:
	_text(70,169,"Which route looks riskier?",24)
	_text(70,201,"Estimated failure on A minus B, in percentage points",16,MUTED)
	# Color plus shape makes each estimate identifiable without color alone.
	for i in 3:
		var x := 79+188*i
		_dot(Vector2(x,230),i,5.5)
		_text(x+15,236,frame.arms[i].label,17,TINT[i])
	var left := GRAPH.position.x
	var right := GRAPH.end.x
	var center := GRAPH.get_center().x
	draw_rect(Rect2(center,GRAPH.position.y,GRAPH.size.x/2,GRAPH.size.y),Color(TEAL,.044))
	for j in 5:
		var y := GRAPH.position.y+j*GRAPH.size.y/4
		_line(left,y,right,y,Color("52717b") if j==2 else RULE)
		_text(62,y+6,["+100","+50","0","−50","−100"][j],15,MUTED,70,HORIZONTAL_ALIGNMENT_RIGHT)
	for j in 7:
		var x := left+j*GRAPH.size.x/6.
		if j==3:
			draw_dashed_line(Vector2(x,GRAPH.position.y),Vector2(x,GRAPH.end.y),GOLD,1.5,5.)
		else:
			_line(x,GRAPH.position.y,x,GRAPH.end.y,Color(RULE,.65))
		_text(x-20,487,str(j*4),15,GOLD if j==3 else MUTED,40,HORIZONTAL_ALIGNMENT_CENTER)
	_text(left,514,"Round",15,MUTED)
	_text(center-170,514,"Routes reverse after round 12",15,GOLD,340,HORIZONTAL_ALIGNMENT_CENTER)
	if frame.round==0:
		draw_rect(Rect2(center-156,339,312,43),PANEL)
		_text(center-156,367,"Waiting for peer journeys",18,INK,312,HORIZONTAL_ALIGNMENT_CENTER)
	else:
		for i in 3:
			_trace(frame.arms[i].history,i)

func _fruit(x:int,y:int,count:int) -> void:
	for i in count:
		var p := Vector2(x+i*16,y-5)
		draw_circle(p,6,GOLD)
		draw_line(p+Vector2(0,-5),p+Vector2(3,-10),TEAL,2.,true)

func _arms(frame:Dictionary) -> void:
	_text(794,169,"Handoff allowed" if handoff else "Same carrier required",24)
	for i in 2:
		var x := 794+i*216
		var route := "A" if i==0 else "B"
		_text(x,202,"Route "+route+" offers",16,MUTED)
		if frame.round>0: _fruit(x+120,201,3 if frame.rich==route else 2)
	for item in [[794,"Model"],[994,"A"],[1075,"B"],[1143,"Pick"],[1205,"Switches"],[1300,"Fruit"]]:
		_text(item[0],248,item[1],15,MUTED)
	for i in 3:
		var a:Dictionary = frame.arms[i]
		var y := 286+72*i
		_line(794,y-25,1366,y-25)
		_dot(Vector2(801,y+2),i,5.5)
		_text(818,y+8,a.label,17,TINT[i])
		_text(928,y-1,"Risk",14,MUTED)
		_text(928,y+23,"Keep",14,MUTED)
		for j in 2:
			var risk:float = a.risk_a if j==0 else a.risk_b
			var x := 984+81*j
			var keep:float = a.keep_a if j==0 else a.keep_b
			_text(x,y-1,"%.0f%%"%(100*risk),17,INK)
			_text(x,y+23,"%.0f%%"%(100*keep),17,TEAL)
		if frame.round>0:
			draw_rect(Rect2(1140,y-14,40,33),TINT[i])
			_text(1140,y+9,a.choice,19,NIGHT,40,HORIZONTAL_ALIGNMENT_CENTER)
		else:
			_text(1140,y+9,"—",19,MUTED,40,HORIZONTAL_ALIGNMENT_CENTER)
		_text(1205,y+8,str(a.switches),18,INK,66,HORIZONTAL_ALIGNMENT_CENTER)
		_text(1296,y+8,str(a.earned),19,GOLD,44,HORIZONTAL_ALIGNMENT_CENTER)
	_line(794,477,1366,477)
	_text(794,501,"Keep = chance the same carrier can serve again.",16,MUTED)
	_text(794,524,"Score = expected fruit now. A replacement can finish duty two." if handoff else "Score = expected fruit now + 2 × keep. Fruit shows duty one.",16,MUTED)

func _draw() -> void:
	if study == null: return
	var f:Dictionary = _display_frame()
	var k := minf(size.x/PAGE.x,size.y/PAGE.y)
	draw_rect(Rect2(Vector2.ZERO,size),Color("051824f5"))
	draw_set_transform((size-PAGE*k)*.5,0,Vector2.ONE*k)
	draw_rect(Rect2(32,24,1376,762),NIGHT)
	draw_rect(Rect2(32,24,1376,762),Color("957e5e"),false,1)
	_lotus(Vector2(101,82))
	_text(160,66,"A V Y A K T A     /     O F F L I N E    S T U D Y",14,GOLD)
	_text(158,109,"The Māyāsura experiment",32)
	_text(738,69,"SEED    %d"%f.seed,15,MUTED)
	_text(738,107,f.mode,21,INK)
	_text(976,69,"ROUND    %02d / 24"%f.round,15,MUTED)
	var status := "Complete" if f.round==ROUNDS else ("Paused" if paused else "Running")
	_text(976,107,"%s    ·    %d×"%[status,speed],21,TEAL)
	_text(1201,69,"PEER DEATHS",15,MUTED)
	_text(1201,107,str(f.deaths),24,ROSE)
	_line(70,129,1366,129)
	if viewing_stage:
		draw_texture_rect(stage.get_texture(),Rect2(70,131,1296,409),false)
		draw_rect(Rect2(82,143,324,37),Color(NIGHT,.91))
		_text(95,168,"3D replay    /    "+("Handoff allowed" if handoff else "Same carrier required"),17,INK)
	else:
		_line(756,154,756,513)
		_chart(f)
		_arms(f)
	draw_rect(Rect2(70,540,1296,60),PANEL)
	draw_rect(Rect2(70,540,4,60),TEAL)
	_text(93,577,"Latest",18,TEAL)
	_text(178,577,f.last if f.last else "Two peers travel each round. The models then choose between the routes.",17,INK,1162)
	if viewing_stage:
		for i in 3:
			var a:Dictionary = f.arms[i]
			var x := 76+438*i
			_dot(Vector2(x,632),i,5.)
			_text(x+15,639,a.label,18,TINT[i])
			_text(x+150,639,"Route %s     ·     %d fruit"%[a.choice,a.earned],17)
	else:
		_text(70,638,"Inspired by the Yoga Vāsiṣṭha",17,GOLD)
		_text(398,638,"Dāma, Vyāla and Kaṭa    /    Bhīma, Bhāsa and Dṛḍha",17,INK)
	_text(70,674,message if message else "Choices and fruit are hypothetical. The observers stay unharmed. This test cannot establish subjective fear or awareness.",17,MUTED,1296)
	if viewing_stage:
		draw_rect(Rect2(1237,143,116,37),Color(NIGHT,.91))
		_key(1243,168,"V","Charts")
	else:
		_key(1170,638,"V","3D replay")
	_line(70,703,1366,703)
	_key(70,750,"Space","Resume" if paused else "Pause")
	_key(230,750,"← →","Step")
	_key(360,750,"F","Speed")
	_key(486,750,"R","Replay")
	_key(622,750,"N","New seed")
	_key(784,750,"X","Loss type")
	_key(930,750,"H","Duty")
	_key(1064,750,"E","Export")
	_key(1229,750,"Esc","Back")

const Study = preload("res://sim/maya.gd")
const PERIOD := 1.5
var clock := 0.
var handoff := false
var previous_hud := true
var previous_mouse := Input.MOUSE_MODE_VISIBLE
var previous_mode := Node.PROCESS_MODE_INHERIT

func open(scene) -> void:
	previous_hud = scene.hud.visible
	previous_mouse = Input.mouse_mode
	previous_mode = scene.island.process_mode
	scene.hud.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	scene.island.process_mode = Node.PROCESS_MODE_DISABLED
	if study==null:
		study = Study.new()
		_restart(scene.pending_seed if scene.lab.visible else scene.world.research_seed,false)
	visible = true
	queue_redraw()

func close(scene) -> void:
	visible = false
	scene.hud.visible = previous_hud
	Input.mouse_mode = previous_mouse
	scene.island.process_mode = previous_mode

func _restart(seed_value:int,cargo:bool,count:=0) -> void:
	study.setup(seed_value,cargo)
	for i in count: study.step()
	clock = 0.
	message = ""
	queue_redraw()

func advance(dt:float) -> void:
	if paused or study.completed>=ROUNDS: return
	clock += dt*speed
	while clock>=PERIOD and study.completed<ROUNDS:
		clock -= PERIOD
		study.step()
		queue_redraw()
	if viewing_stage: _render_stage()

func _render_stage() -> void:
	if stage==null:
		stage = preload("res://visuals/maya_stage.gd").new()
		add_child(stage)
	var phase := 1. if paused or study.completed>=ROUNDS else clock/PERIOD
	stage.render(study,phase)
	queue_redraw()

func handle(scene,e:InputEvent) -> void:
	if not e is InputEventKey or not e.pressed or e.echo: return
	var cargo:bool = study.mode=="Lost cargo"
	match e.keycode:
		KEY_ESCAPE,KEY_Y:
			close(scene)
			return
		KEY_V: viewing_stage = not viewing_stage
		KEY_SPACE: paused = not paused
		KEY_F: speed = 1 if speed==8 else speed*2
		KEY_LEFT:
			paused = true
			_restart(study.number,cargo,maxi(0,study.completed-1))
		KEY_RIGHT:
			paused = true
			clock = 0.
			study.step()
		KEY_R,KEY_N:
			_restart(study.number+int(e.keycode==KEY_N),cargo)
			paused = false
		KEY_X: _restart(study.number,not cargo,study.completed)
		KEY_H:
			handoff = not handoff
			message = ""
		KEY_E: _export()
	if viewing_stage: _render_stage()
	queue_redraw()

func _export() -> void:
	if study.completed==0:
		message = "Advance at least one round to export."
		return
	var dir := "user://research/maya-%d-%s-%d-%d"%[study.number,"cargo" if study.mode=="Lost cargo" else "mortality",int(Time.get_unix_time_from_system()),Time.get_ticks_usec()]
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))==OK and Study.write_table(dir+"/choices.csv",Study.HEAD,study.rows) and Study.write_table(dir+"/audit.csv",Study.AUDIT,study.audit):
		message = "Both policies for carrier continuity saved in "+dir
	else:
		message = "Could not save both CSV files. Check the research folder."

func _display_frame() -> Dictionary:
	var f:Dictionary = study.frame()
	if not handoff: return f
	# Switch the duty while holding evidence and scoring draws fixed.
	var copy := f.duplicate(true)
	for a in copy.arms:
		a.choice = "—"
		a.earned = 0
		a.switches = 0
	for i in study.audit.size():
		var record:Array = study.audit[i]
		var a:Dictionary = copy.arms[i%3]
		var choice:String = record[Study.AUDIT.find("handoff")]
		var offer:String = study.rows[i][Study.HEAD.find("rich")]
		var payoff:int = record[Study.AUDIT.find("return_"+choice.to_lower())]
		a.switches += int(i>=3 and a.choice!=choice)
		a.choice = choice
		a.earned += payoff*(3 if choice==offer else 2)
	return copy

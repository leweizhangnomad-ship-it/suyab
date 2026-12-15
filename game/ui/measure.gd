extends Control
## A projection of the real rule volumes for the optional judgement view.
const Bout = preload("res://combat/bout.gd")
const Travel = preload("res://combat/travel.gd")
const Guard = preload("res://combat/keeper.gd")
const Pilot = preload("res://combat/pilgrim.gd")
const PAPER := Color("ffeacf")
const GREEN := Color("82ffcf")
const GOLD := Color("ffd46d")
const RED := Color("ff745b")

var camera: Camera3D
var bout: Bout
var offline := false
var font := SystemFont.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	font.font_names = PackedStringArray(["Hiragino Sans GB","Heiti SC","Noto Sans CJK SC"])


func diagnostic(sample:Bout,lens:Camera3D) -> void:
	bout = sample
	camera = lens
	queue_redraw()


func line(points:Array, color:Color) -> void:
	var prev := Vector2.ZERO
	var good := false
	for base:Vector2 in points:
		var p := Travel.world(base,.047)
		if camera.is_position_behind(p):
			good = false
			continue
		var projected := camera.unproject_position(p)*size/Vector2(camera.get_viewport().size)
		if good:
			draw_line(prev,projected,color,2.,true)
		good = true
		prev = projected


func arc(origin:Vector2, dir:Vector2, r:float, half:float, tone:Color) -> void:
	var points := []
	if half<PI: points.append(origin)
	for i in 65:
		points.append(origin+dir.rotated((float(i)/32.-1.)*half)*r)
	if half<PI: points.append(origin)
	line(points,tone)


func _draw() -> void:
	if not visible or bout==null: return
	var pilot := bout.hero
	var boss := bout.boss
	var shot := pilot.sequence if pilot.action==Pilot.STRIKE else 0
	arc(Vector2.ZERO,Vector2.ONE.normalized(),Travel.RIM,PI,Color(GOLD,.6))
	arc(pilot.pos,Vector2.RIGHT,.31,PI,GREEN if pilot.roll_safe() else PAPER)
	arc(pilot.pos,pilot.front(),Pilot.REACH[shot],acos(.44 if shot==2 else .29),GREEN if pilot.active_tick else Color(GREEN,.43))
	arc(boss.pos,Vector2.RIGHT,Travel.GAP,PI,Color(PAPER,.4))
	if boss.action==Guard.CAST:
		var color := RED if boss.active() else GOLD
		match boss.shape:
			Guard.CIRCLE:
				arc(boss.contact,Vector2.RIGHT,boss.radius_hit,PI,color)
			Guard.SECTOR:
				arc(boss.pos,boss.front(),boss.radius_hit,boss.width,color)
			Guard.LANE:
				var end := boss.pos+boss.front()*boss.radius_hit
				var edge := Travel.right(boss.front())*boss.width
				line([boss.pos-edge,boss.pos+edge,end+edge,end-edge,boss.pos-edge],color)
	var detail := [
		"逻辑步 %05d    %s    间距 %.2f m"%[bout.frame,"离线回放" if offline else "渲染 %3d FPS"%Engine.get_frames_per_second(),bout.hero.pos.distance_to(boss.pos)],
		"行者    %s  %02d    精力 %03d    %s"%[["移动","翻滚","攻击","受击","倒地"][pilot.action],pilot.age,roundi(pilot.stamina),"无敌" if pilot.roll_safe() else ("命中窗" if pilot.active_tick else "")],
		"守门人    %s  %02d    %s"%[["追踪",Guard.NAMES[boss.move_id],"倒地"][boss.action],boss.age,"命中窗 %03d"%boss.impact_at if boss.action==Guard.CAST else ""],
		"缓冲    闪避 %02d    攻击 %02d    停顿 %d"%[pilot.evade_buf,pilot.attack_buf,bout.freeze],
		"命中 %02d    受击 %02d    %s"%[bout.hits,bout.wounds,bout.last_reason]]
	draw_rect(Rect2(1325,39,538,217),Color(.02,.025,.028,.83))
	for i in detail.size():
		draw_string(font,Vector2(1350,80+i*36),detail[i],HORIZONTAL_ALIGNMENT_LEFT,-1,23,PAPER)

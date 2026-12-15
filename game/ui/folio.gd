extends "res://ui/ink.gd"
const Bout = preload("res://combat/bout.gd")
const Pilot = preload("res://combat/pilgrim.gd")
const Guard = preload("res://combat/keeper.gd")
const City = preload("res://stage/city.gd")
enum {TITLE, PLAY, PAUSE, NOTES, END}
const ACTIONS := {
	"duel":"开始对战","drill":"单招练习","guide":"操作说明","quit":"退出游戏",
	"resume":"继续对战","again":"重新挑战","review":"复看本局","home":"返回标题","return":"返回"}
const LEFT := 173.
const NAMEPLATE = preload("res://inputs/inscription.png")
const ROSETTE = preload("res://inputs/rosette.png")
var review_events := []
var review_ticks := 1
var page := TITLE
var previous := TITLE
var focus := 0
var options: Array = []
var elapsed := .0
var pulsing := .0
var fight: Bout
var scene: City
var muted := false
var pad := false
var shot := .0
var fade := 1.
var noted := ""
var until := .0
var hero_life := 1.
var rival_life := 1.
var fuel := 1.
var hp_lock := .0
var boss_lock := .0
var flashes := .0
var header := .0
var flash_evade := .0
var last_time := .0
var replaying := false
var half_speed := false
var hold_replay := false
var linked:=false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	install()
	open(TITLE)


func open(mode:int) -> void:
	previous = page
	page = mode
	focus = 0
	elapsed = .0
	options = []
	match page:
		TITLE:
			options = ["duel","drill","guide","quit"]
			fade = 1.
		PLAY:
			if previous!=PAUSE and previous!=NOTES:
				fade = .91
				hero_life = 1.
				fuel = 1.
				rival_life = 1.
				hp_lock = .0
				boss_lock = .0
				header = .0
				shot = .0
				flashes = .0
				flash_evade = .0
				until = .0
		PAUSE:
			options = ["resume","again","guide","home","quit"]
			if linked: options.insert(3,"town")
		NOTES:
			options = ["return"]
		END:
			options = ["again","review","home"]
			if linked: options.insert(2,"town")
			until = .0


func start(practice:bool, repeated:bool) -> void:
	# A fresh bout can also be requested from the pause page.
	page = TITLE
	open(PLAY)
	header = 2.72 if practice else (.0 if repeated else 3.8)


func announce(words:String, seconds:=1.54) -> void:
	noted = words
	until = seconds


func move_focus(increment:int) -> void:
	if options.size()>0:
		focus = posmod(focus+increment,options.size())


func point_for(i:int) -> Vector2:
	match page:
		TITLE: return Vector2(LEFT,684.+i*74.)
		PAUSE: return Vector2(LEFT,486.+i*78.)
		NOTES: return Vector2(LEFT,943.)
		END: return Vector2(LEFT,725.+i*71.) if linked else Vector2(LEFT,746.+i*73.)
	return Vector2.ZERO


func hit_test(pos:Vector2) -> int:
	for i in options.size():
		if Rect2(point_for(i)-Vector2(62.,49.),Vector2(377.,69.)).has_point(pos):
			return i
	return -1


func read_events(sim:Bout) -> void:
	if &"hurt" in sim.signals:
		shot = .89
		hp_lock = .32
	if &"strike" in sim.signals:
		boss_lock = .273
		flashes = .255
	if &"evaded" in sim.signals:
		flash_evade = .28


func present(sim:Bout, city:City, delta:float) -> void:
	fight = sim
	scene = city
	elapsed += delta
	pulsing += delta
	until = maxf(.0,until-delta)
	fade = maxf(.0,fade-3.91*delta)
	var playing := page==PLAY
	if playing:
		header = maxf(.0,header-delta)
		shot = maxf(.0,shot-2.5*delta)
		flashes = maxf(0.,flashes-delta)
		flash_evade = maxf(0.,flash_evade-delta)
		hp_lock = maxf(.0,hp_lock-delta)
		boss_lock = maxf(.0,boss_lock-delta)
		fuel = move_toward(fuel,sim.hero.stamina/Pilot.FOCUS,delta*.928)
		if hp_lock<=.0:
			hero_life = move_toward(hero_life,float(sim.hero.hp)/Pilot.LIFE,delta*.81)
		if boss_lock<=.0:
			rival_life = move_toward(rival_life,float(sim.boss.hp)/Guard.LIFE,delta*.293)
	var danger := .0
	if playing and fight.hero.hp<=28 and fight.result==Bout.LIVE:
		danger = .31+.181*sin(pulsing*5.678)
	layer.set_shader_parameter("veil",.0 if playing else (smoothstep(.0,.48,elapsed) if page==END else 1.))
	layer.set_shader_parameter("help",float(page==NOTES))
	layer.set_shader_parameter("fade",fade)
	layer.set_shader_parameter("landing",float(playing))
	layer.set_shader_parameter("low",danger)
	layer.set_shader_parameter("shock",shot if playing else .0)
	queue_redraw()


func _draw() -> void:
	if not fight: return
	match page:
		TITLE: cover()
		PLAY: meters()
		PAUSE: intermission()
		NOTES: instructions()
		END: outcome()
	if replaying: playback()
	if page!=PLAY:
		menu()
		footer()
	if until>0.:
		var a := clampf(until*4.,.0,1.)
		ribbon(Vector2(841.,94.),238.,48.,NIGHT,a*.73)
		text_at(noted,Vector2(960.,105.),26,Color(PAPER,a),plain,.5,2.)


func cover() -> void:
	var opacity := smoothstep(.0,.51,elapsed)
	var drop := 12.*(1.-opacity)
	var panel := Rect2(116.,68.+drop,193.,556.483)
	draw_texture_rect(NAMEPLATE,Rect2(panel.position+Vector2(3.,6.),panel.size),false,Color(ASH,.64*opacity))
	draw_texture_rect(NAMEPLATE,panel,false,Color(1.,1.,1.,opacity))
	vertical("守门人",Vector2(353,146.+drop),38,57.,Color(GOLD,opacity),book)
	hairline(Vector2(353,298.),Vector2(353,436.),Color(GOLD,.68*opacity))
	diamond(Vector2(353,285.),5.,Color(GOLD,opacity))
	diamond(Vector2(353,447.),6.,Color(GOLD,opacity),1.3)
	seal(Vector2(353,521.),"安西")


func playback() -> void:
	var mode := "暂停" if hold_replay else ("半速" if half_speed else "原速")
	var n := mini(review_ticks,fight.elapsed)
	var a := Vector2(80.,254.)
	var width := 429.
	ribbon(a+Vector2(0.,-4.),width,131.,NIGHT,.61)
	text_at("复看  ·  "+mode,a+Vector2(0.,-24.),29,GOLD,title)
	text_at("%d / %d"%[n,review_ticks],a+Vector2(width,-24.),23,SAND,plain,1.)
	draw_line(a,a+Vector2(width,0.),Color(SILT,.77),3.)
	draw_line(a,a+Vector2(width*n/review_ticks,0.),Color(PAPER,.91),3.)
	for rec:Dictionary in review_events:
		var pos := a+Vector2(width*(rec.tick+1)/review_ticks,.0)
		var ink := JADE if rec.event=="evaded" else (Color("fe7345") if rec.event=="hurt" else GOLD)
		diamond(pos,5.5 if rec.event=="hurt" else 3.5,ink)
	diamond(a+Vector2(width*n/review_ticks,.0),8.,PAPER,2.)
	var command := "X 变速   A 暂停   十字右 单步   B 返回" if pad else "空格 变速   P 暂停   → 单步   Esc 返回"
	text_at(command,a+Vector2(.0,45.),22,PAPER,plain)


func intermission() -> void:
	text_at("花 石 庭",Vector2(LEFT,211),30,GOLD,book,.0,5.)
	text_at("暂 歇",Vector2(LEFT-4.,351.),104,PAPER,title,.0,2.)
	hairline(Vector2(LEFT,404.),Vector2(513.,404.),Color(GOLD,.66))
	diamond(Vector2(524,404),5.,GOLD,1.3)


func menu() -> void:
	for i in options.size():
		var active := focus==i
		var point := point_for(i)
		if active:
			var wave := sin(pulsing*3.)
			ribbon(point+Vector2(-28.,-14.),275.,54.,Color("63341b"),.34+.051*wave)
			hairline(point+Vector2(-35.,26.),point+Vector2(211.,26.),Color(GOLD,.62))
			hairline(point+Vector2(218.,26.),point+Vector2(248.,26.),Color(GOLD,.43))
			var eye := point+Vector2(-37.,-13.)
			diamond(eye,14.+wave,GOLD,1.71)
			diamond(eye,8.3,Color("a4311c"))
			diamond(eye,4.,PAPER)
			draw_line(eye-Vector2(27.,0),eye-Vector2(13.,0),GOLD,1.7,true)
		var words: String = "重返街巷" if options[i]=="town" else ACTIONS[options[i]]
		text_at(words,point,39 if active else 35,PAPER if active else Color("cfc4ae"),
			title if active else book,0.,7.)


func footer() -> void:
	hairline(Vector2(116.,985.),Vector2(1804.,985.),Color(LINE,.45))
	diamond(Vector2(102,985),4.7,GOLD)
	diamond(Vector2(1818,985),4.7,GOLD)
	var nav := "方向键  选择       回车  确认" if not pad else "方向键  选择       A  确认       B  返回"
	if page==NOTES: nav = "B  返回" if pad else "Esc  返回"
	if page==END: nav = "A  确认       B  回标题" if pad else "R  立即再战       Esc  回标题"
	text_at(nav,Vector2(116,1038),23,SAND,plain)
	var commands := "M   %s        V   %s        F   %s"%["开声音" if muted else "静音","切换清晰" if scene.light else "切换流畅","窗口" if get_window().mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN] else "全屏"]
	text_at(commands,Vector2(1804,1038),23,SAND,plain,1.)


func instructions() -> void:
	text_at("操作说明",Vector2(150,169),79,PAPER,title,.0,7.)
	text_at("花 石 庭",Vector2(1752,157),31,GOLD,book,1.,3.)
	hairline(Vector2(151,217),Vector2(1756,217),Color(GOLD,.673))
	var headers := ["动作","键鼠","手柄"]
	var cols := [169.,597.,1192.]
	for i in 3:
		text_at(headers[i],Vector2(cols[i],292),29,GOLD,book,.0,5.)
	var rows := [
		["移动","W A S D   或   方向键","左摇杆"],
		["普通攻击","鼠标左键   或   J","X   或   RB"],
		["翻滚","空格   /   鼠标右键   /   K","A   或   B"],
		["锁定与解除","Q   /   Tab   /   鼠标中键","Y   或   按下右摇杆"],
		["自由视角","解除锁定后移动鼠标","解除锁定后转动右摇杆"],
		["暂停","Esc   或   P","菜单键"]]
	for i in rows.size():
		var y := 366.+64.*i
		for j in 3:
			text_at(rows[i][j],Vector2(cols[j],y),30,PAPER if j==0 else Color("ded9cf"),plain)
	hairline(Vector2(151,732.),Vector2(1756,732.),Color(GOLD,.53))
	text_at("朝移动方向翻滚，原地翻滚会后撤。普通攻击可连续点按三次，收招后才能闪避。",Vector2(169,796),30,PAPER,book)
	text_at("青条上的短线标出一次翻滚所需的精力。R 重新挑战，G 查看判定，H 查看操作。",Vector2(169,851),28,SAND,book)


func outcome() -> void:
	var win := fight.result==Bout.WON
	var alpha := smoothstep(.0,.45,elapsed)
	var warm := GOLD if win else Color("f5996a")
	text_at("花 石 庭",Vector2(LEFT,211),32,Color(warm,alpha),book,.0,6.)
	text_at("出关" if win else "风止",Vector2(LEFT-12.,405.-12.*alpha),142,Color(PAPER,alpha),title,.0,6.)
	seal(Vector2(502.,341.),"得胜" if win else "落败")
	hairline(Vector2(LEFT,455.),Vector2(602.,455.),Color(warm,.56))
	diamond(Vector2(610.,455.),4.4,warm)
	var secs := roundi(last_time)
	var word := "用时 %02d:%02d    命中 %d    闪过 %d    受击 %d"%[secs/60,secs%60,fight.hits,fight.dodges,fight.wounds]
	text_at(word,Vector2(LEFT,524.),27,Color(PAPER,alpha),plain)
	var verdict := "风过空门，驼铃又响了。"
	if not win:
		var beat: String = Guard.NAMES[fight.boss.move_id]
		if fight.boss.move_id==Guard.PAIR: beat += "第二拍" if fight.boss.reply else "第一拍"
		verdict = "最后一击　%s  ·  %s"%[beat,fight.last_reason]
	text_at(verdict,Vector2(LEFT,593.),32,Color(warm,alpha),book)
	if win:
		text_at("复看时按右方向键，可逐步看清动作。",Vector2(LEFT,653.),25,Color(SAND,alpha),book)
	elif not fight.practice:
		var left := ceili(100.*fight.boss.hp/Guard.LIFE)
		var cue: String = ["等掌势下沉再滚开。","看肩膀，横扫会跟着它转。","第一扫过后，留力再滚一次。","向两侧离开冲势。"][fight.boss.move_id]
		if fight.last_reason=="精力不足": cue = "收手早一点，留出一次翻滚。"
		text_at("守门人剩余气血 %d%%   ·   "%left+cue,Vector2(LEFT,652.),25,Color(SAND,alpha),book)


func meters() -> void:
	var opacity := 1.-smoothstep(.0,43.,fight.finish_age)
	if opacity<=.0: return
	var pilot := fight.hero
	var guard := fight.boss
	var hp := float(pilot.hp)/Pilot.LIFE
	var flank := Vector2(113.,101.)
	var e := pilot.stamina/Pilot.FOCUS
	meter(Vector2(152.,85.),362.,19.,hp,hero_life,Color("952d21"),Color("ec5433"),opacity)
	meter(Vector2(152.,118.),281.,9.,e,fuel,Color("3e8879"),JADE,opacity)
	var tick := 152.+281.*Pilot.DODGE_COST/Pilot.FOCUS
	var affordable := pilot.stamina+.0001>=Pilot.DODGE_COST
	var marker := PAPER if affordable else Color("ff9862")
	draw_line(Vector2(tick,110.),Vector2(tick,126.),Color(marker,.93*opacity),2.2)
	diamond(Vector2(tick,130.),3.,Color(marker,.91*opacity))
	draw_circle(flank,49.,Color(NIGHT,.91*opacity),true,-1.,true)
	if pilot.exhausted>0:
		text_at("精力不足",Vector2(152.,166.),24,Color(GOLD,opacity),plain)
	draw_texture_rect(ROSETTE,Rect2(flank-Vector2(49,49),Vector2(98,98)),false,Color(1.,1.,1.,opacity))
	if flash_evade>.0:
		draw_arc(flank,50.+(1.-flash_evade/.28)*9.,.0,TAU,60,Color(JADE,opacity*flash_evade/.28),2.,true)
	if fight.view.locked and fight.result==Bout.LIVE:
		lock_mark()
	if fight.practice:
		practice_info()
	else:
		var life := float(guard.hp)/Guard.LIFE
		meter(Vector2(422.,1013.),1076.,14.,life,rival_life,Color("942c1d"),Color("de492c"),opacity)
		var banner := "守门人  ·  引路客"
		text_at(banner,Vector2(960.,980.),36,Color(PAPER,opacity),title,.5,4.)
		diamond(Vector2(754.,968.),4.5,Color(GOLD,opacity))
		diamond(Vector2(1166.,968.),4.5,Color(GOLD,opacity))
		for flip in [-1.,1.]:
			var edge := Vector2(960.+flip*207.,968.)
			hairline(edge+Vector2(11.*flip,.0),edge+Vector2(136.*flip,.0),Color(SILT,.88*opacity))
			diamond(edge+Vector2(144.*flip,.0),3.,Color(GOLD,.9*opacity))
			var rim := Vector2(960.+flip*560.,1013.)
			diamond(rim,11.,Color(GOLD,.86*opacity),1.7)
			diamond(rim,5.,Color(RUBY,opacity))
			hairline(rim+Vector2(11.*flip,0.),rim+Vector2(43.*flip,0.),Color(GOLD,.73*opacity))
		if flashes>.0:
			text_at(str(fight.last_strike),Vector2(1498.,979.-(1.-flashes/.255)*12),32,Color(GOLD,opacity*minf(1.,flashes*9)),plain,1.)
	if header>.0 and not fight.practice and until<=.0 and not pad and not replaying:
		var a := opacity*smoothstep(.0,.72,header)
		text_at("WASD 移动    空格 翻滚    J 攻击    H 操作",Vector2(1845.,83.),24,Color(PAPER,a),plain,1.)


func practice_info() -> void:
	var g := fight.boss
	var phase := "近身" if g.action==Guard.WALKING else "蓄势"
	if g.action==Guard.CAST:
		if g.age>=g.fixed_at: phase = "落掌"
		if g.age>g.impact_at+5: phase = "收势"
	if flash_evade>.0: phase = "避开"
	var words := "单招练习  ·  封门    /    "+phase
	text_at(words,Vector2(960,959.),34,PAPER,title,.5,3.)
	text_at("累计命中 %d     闪过 %d     G 查看判定"%[fight.hits,fight.dodges],Vector2(960.,1011.),23,SAND,plain,.5)


func lock_mark() -> void:
	var marker := scene.giant.point("Trunk",Vector3(0,.79,.56))
	if scene.camera.is_position_behind(marker): return
	var pos := scene.camera.unproject_position(marker)*size/Vector2(scene.target.size)
	var tint := JADE if flash_evade>.0 else PAPER
	var r := 10.+sin(pulsing*3.1)*1.12+flash_evade*18.
	diamond(pos,r+1.,Color(ASH,.79),3.4)
	diamond(pos,r,tint,1.9)
	diamond(pos,3.8,tint)

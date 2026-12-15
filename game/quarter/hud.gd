extends "res://quarter/atlas.gd"
## Layout in 1920 × 1080. Foreground stays at native window resolution.
const Margins=preload("res://quarter/margins.gd")
const NAMEPLATE=preload("res://inputs/inscription.png")
enum {ROAD, GUIDE, BREAK, TITLE, HELP, ITEM}
const COMMANDS={
	"entry":"入城漫游","duel":"直抵花石庭","drill":"单招练习","help":"操作说明","quit":"退出游戏",
	"resume":"继续行走","title":"返回标题","map":"展开舆图","back":"合卷","restart":"返回旧市口"
}
var page:=ROAD
var label_time:=.0
var hints:=12.
var threshold:=false
var quiet:=false
var clock:=.0
var crowd
var reduced:=false
var muted:=false
var options:Array=[]
var focus:=0
var elapsed:=.0
var noted:=""
var until:=.0
var near_item:=""
var reading:=""
var linger:=.0
var continuing:=false


func _ready()->void:
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	install()


func show_page(next:int)->void:
	page=next
	focus=0
	elapsed=.0
	options=[]
	if page==TITLE: options=["entry","duel","drill","help","quit"]
	elif page==BREAK: options=["resume","map","help","restart","title","quit"]
	elif page in [HELP,ITEM,GUIDE]: options=["back"]
	if page==ITEM: reading=near_item
	queue_redraw()


func point_for(i:int)->Vector2:
	match page:
		TITLE: return Vector2(184.,611.+i*79.)
		BREAK: return Vector2(177.,465.+i*85.)
		HELP: return Vector2(172.,938.)
		ITEM: return Vector2(172.,887.)
		GUIDE: return Vector2(976.,1044.)
	return Vector2.ZERO


func select(where:Vector2)->int:
	for n in options.size():
		var pos:=point_for(n)
		if Rect2(pos-Vector2(65,51),Vector2(360,69)).has_point(where): return n
	return -1


func cycle(stride:int)->void:
	if options: focus=posmod(focus+stride,options.size())


func toast(line:String)->void:
	noted=line
	until=1.72


func at_court(site:Vector2)->bool:
	return grid.door.distance_to(site)<2.25 and site.y<32.


func update(hero,dt:float)->void:
	place=hero.person.pos
	bearing=hero.compass
	elapsed+=dt
	until=maxf(.0,until-dt)
	if page==ROAD:
		hints=maxf(.0,hints-dt)
		clock+=dt
		var now:String=grid.district(place)
		if district!=now:
			district=now
			label_time=3.25
		label_time=maxf(.0,label_time-dt)
		threshold=at_court(place)
		var next:="" if threshold else Margins.closest(grid,place,bearing,hero.aim)
		if near_item!=next:
			near_item=next
			linger=.0
		linger+=dt
	elif page==GUIDE:
		district=grid.district(place)
	layer.set_shader_parameter("veil",.055 if page==ROAD else 1.)
	layer.set_shader_parameter("margin",1. if page==ITEM else .0)
	layer.set_shader_parameter("caption",1. if page==TITLE else .0)
	layer.set_shader_parameter("help",.88 if page in [HELP,GUIDE] else .0 if page in [TITLE,ITEM] else .361)
	layer.set_shader_parameter("fade",.0)
	queue_redraw()


func cover()->void:
	var a:=smoothstep(.0,.54,elapsed)
	var drop:=12.*(1.-a)
	var panel:=Rect2(124.,51.+drop,177.,510.)
	draw_texture_rect(NAMEPLATE,Rect2(panel.position+Vector2(3.,6.),panel.size),false,Color(ASH,.67*a))
	draw_texture_rect(NAMEPLATE,panel,false,Color(1.,1.,1.,a))
	vertical("两城之间",Vector2(352,138.+drop),42,58.,Color(GOLD,a),book)
	diamond(Vector2(352,346),5.,Color(GOLD,a))
	hairline(Vector2(352,351),Vector2(352,382),Color(GOLD,.693*a))
	seal(Vector2(352,453),"碎叶")
	ribbon(Vector2(1522,870),293.,139.,NIGHT,.59*a)
	text_at("楚河谷",Vector2(1788,860),29,PAPER,title,1.,8.)
	text_at("七世纪末　　日暮",Vector2(1788,915),26,SAND,book,1.,3.)


func footer()->void:
	hairline(Vector2(116.,985.),Vector2(1804.,985.),Color(LINE,.45))
	diamond(Vector2(102,985),4.7,GOLD)
	diamond(Vector2(1818,985),4.7,GOLD)
	var nav:="十字键  选择　　 A  确认" if pad else "方向键　选择　　 回车　确认"
	if page==HELP: nav="B  返回" if pad else "Esc　返回"
	if page==BREAK: nav+=("　　 B  继续" if pad else "　　 Esc　继续")
	text_at(nav,Vector2(116,1037),24,SAND,plain)
	var screen:=get_window().mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]
	var tools:="M   %s　　 V   %s　　 F   %s"%["开声音" if muted else "静音","切到清晰" if reduced else "切到流畅","窗口" if screen else "全屏"]
	if page==TITLE: ribbon(Vector2(1408,1029),402.,52.,NIGHT,.554)
	text_at(tools,Vector2(1804,1037),24,SAND,plain,1.)


func buttons()->void:
	for i in options.size():
		var at:=point_for(i)
		var hot:=focus==i
		var z:=sin(elapsed*3.)
		if hot:
			var eye:=at+Vector2(-42,-14)
			ribbon(at+Vector2(-23,-16),277.,52.,Color("783b1b"),.43+.076*z)
			hairline(at+Vector2(-24.,25.),at+Vector2(178.,25.),Color(GOLD,.782))
			hairline(at+Vector2(187.,25.),at+Vector2(248.,25.),Color(GOLD,.48))
			diamond(eye,15.+1.082*z,GOLD,1.72)
			diamond(eye,9.4,RUBY)
			diamond(eye,4.55,PAPER)
			draw_line(eye-Vector2(27.,.0),eye-Vector2(14.,.0),GOLD,1.71,true)
		var words:String="继续漫游" if options[i]=="entry" and continuing else COMMANDS[options[i]]
		text_at(words,at,40 if hot else 36,PAPER if hot else Color("dbcdb5"),
				title if hot else book,.0,6.)


func instruction()->void:
	text_at("行路与对战",Vector2(150,158),78,PAPER,title,.0,6.)
	text_at("两 城 之 间",Vector2(1752,150),31,GOLD,book,1.,3.)
	hairline(Vector2(151,203),Vector2(1756,203),Color(GOLD,.672))
	var keys:=[
		["入城漫游","W A S D　行走　　Shift　慢步","左摇杆　 行走　　LB　慢步"],
		["环顾与细看","移动鼠标或方向键　　按住右键","右摇杆　　扣住 LT"],
		["看注记、入庭","E　　只在靠近时可用","A"],
		["舆图与歇脚","Tab　舆图　　 Esc　歇脚","Y　舆图　　 菜单键　歇脚"],
		["进攻与闪避","左键或 J　进攻　　空格或 K　翻滚","X 或 RB　进攻　　A 或 B　翻滚"],
		["锁定与解除","Q 或 Tab　　 解锁后移动鼠标","Y 或按右摇杆　　 解锁后拨右摇杆"],
		["重新挑战","R　　　Esc　暂停","菜单键　暂停并选择重试"]]
	for j in 3:
		text_at(["动作","键鼠","手柄"][j],Vector2([164.,536.,1191.][j],263.),28,GOLD,plain,.0,6.)
	for i in keys.size():
		var y:=333.+i*60.+(25. if i>=4 else .0)
		for j in 3:
			text_at(keys[i][j],Vector2([164.,536.,1191.][j],y),30,PAPER if j==0 else Color("ddd6c8"),plain)
	hairline(Vector2(151,551),Vector2(1756,551),Color(SAND,.338))
	hairline(Vector2(151,760),Vector2(1756,760),Color(GOLD,.531))
	text_at("漫游时可沿街折返。只在花石庭前按下确认才会开战。H 隐去街面提示，再按一次恢复。",Vector2(165,817),28,SAND)
	text_at("对战时可连续进攻三次，收招后才能闪避。按 H 可查看对战说明。",Vector2(165,863),28,SAND)


func story()->void:
	if reading not in Margins.PAGES: return
	var page_data:Array=Margins.PAGES[reading]
	var ink_color:=JADE if page_data[7]!="故事虚构" else GOLD
	text_at(district,Vector2(141,191),29,SAND,book,.0,6.)
	diamond(Vector2(121,181),5.71,GOLD)
	text_at(page_data[5],Vector2(136,311),66,PAPER,title,.0,3.)
	text_at(page_data[6],Vector2(141,387),29,GOLD,book)
	hairline(Vector2(142,456),Vector2(650,456),Color(GOLD,.588))
	diamond(Vector2(667,456),5.,GOLD,1.72)
	text_at(page_data[7],Vector2(142,516),25,ink_color,plain,.0,5.)
	var lines=page_data[8].split("\n")
	for j in lines.size():
		text_at(lines[j],Vector2(142,582+j*49),29,PAPER,book)
	text_at(page_data[9],Vector2(142,819),23,SAND,book)
	text_at("B   合卷" if pad else "E   合卷",point_for(0),27,GOLD,plain,.0,2.)
	diamond(point_for(0)-Vector2(22,9),8.,GOLD,1.71)


func _draw()->void:
	match page:
		ROAD: road()
		GUIDE: chart()
		ITEM: story()
		TITLE:
			cover()
			buttons()
			footer()
		BREAK:
			text_at("歇脚", Vector2(156,276),97,PAPER,title,0,16)
			text_at(district,Vector2(166,349),35,GOLD)
			hairline(Vector2(164,383),Vector2(493,383),Color(GOLD,.693))
			buttons()
			footer()
		HELP:
			instruction()
			buttons()
			footer()
	if until>.0:
		var alpha:=smoothstep(.0,.248,until)
		ribbon(Vector2(790,113),340.,58.,NIGHT,.744*alpha)
		text_at(noted,Vector2(960,124),28,Color(PAPER,alpha),plain,.5,2.)


func road()->void:
	if quiet: return
	if label_time>0:
		var fade := smoothstep(.0,.84,label_time)
		var tag_width:=title.get_string_size(district,HORIZONTAL_ALIGNMENT_LEFT,-1,43).x+8.*(district.length()-1)
		ribbon(Vector2(68,102),tag_width+77.,68.,NIGHT,.46*fade)
		text_at(district, Vector2(122,119),43,Color(PAPER,fade),title,.0,8.)
		diamond(Vector2(92,102),9.,Color(GOLD,fade),1.62)
	if threshold:
		ribbon(Vector2(729,901),461,61,NIGHT,.84)
		text_at(("A" if pad else "E")+"　踏入花石庭",Vector2(960,913),33,PAPER,title,.5,5.)
	elif crowd!=null and crowd.fade>.005:
		var alpha:float=crowd.fade
		var width:=minf(1142.,maxf(538.,float(crowd.words.length())*36.+108.))
		ribbon(Vector2(960.-width*.5,901),width,104,NIGHT,.77*alpha)
		var radius:=float(crowd.name.length())*14.+17.
		for s in [-1.,1.]:
			hairline(Vector2(960.+s*radius,876),Vector2(960.+s*(radius+58.),876),Color(GOLD,.647*alpha))
		text_at(crowd.name,Vector2(960,884),24,Color(GOLD,alpha),title,.5,4.)
		text_at(crowd.words,Vector2(960,933),35,Color(PAPER,alpha),book,.5,.93)
	if hints>.0 and (crowd==null or crowd.fade<.02):
		var alpha := smoothstep(.0,2.,hints)
		var words := "左杆　行走　　 右杆　环顾　　 LT　细看　　 Y　舆图" if pad else "W A S D　行走　　 Shift　慢步　　 鼠标右键　细看　　 Tab　舆图　　 Esc　歇脚"
		var keys:=plain.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x
		ribbon(Vector2(913.-keys*.5,1003),keys+94.,54.,NIGHT,.66*alpha)
		text_at(words,Vector2(960,1013),24,Color(PAPER,alpha),plain,.5)
	if near_item!="" and linger>.362 and not threshold:
		var a:=smoothstep(.362,.691,linger)
		var at:=Vector2(1781.,813. if hints>.0 or (crowd!=null and crowd.fade>.015) else 955.)
		var caption:String=("A" if pad else "E")+"　"+Margins.PAGES[near_item][5]
		var w:=plain.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,27).x
		ribbon(at-Vector2(w+27.,8.),w+46.,52.,NIGHT,.664*a)
		text_at(caption,at,27,Color(GOLD,a),plain,1.)

extends "res://ui/ink.gd"
## The map is drawn from the same rectangles as the walk. Brick and roof
## marks are cartographic signs. No geometry is required to display the map.
const Paper=preload("res://inputs/grain.png")
const SCALE:=9.127
const SEPIA:=Color("423327")
const SHEET:=Color("dfc293")
const SEAL:=Color("a1311b")
const TEAL:=Color("215d57")
const TRACKS:=[
	["旧市口",-46.,34.87,-35.,36.748],
	["客舍",-55.51,21.5,-55.51,21.5],
	["商宅院",-37.,-19.76,-37.,-19.76],
	["井市",-22.36,14.43,-19.,21.64],
	["折门",.0,.0,-9.,-8.4],
	["值房",15.2,7.16,15.2,7.16],
	["大云寺",25.,-31.7,25.,-31.7],
	["东街",30.,-5.12,31.7,2.83],
	["花石庭",42.,32.,41.,39.025]
]
var grid
var place:=Vector2.ZERO
var district:=""
var bearing:=.0
var trail:=true
var pad:=false


func pin(p:Vector2)->Vector2:
	return Vector2(918,535)+p*SCALE


func route(points:Array,tone:Color,weight:float)->void:
	var drawpoints:=PackedVector2Array()
	for p:Array in points: drawpoints.append(pin(grid.point(p)))
	draw_polyline(drawpoints,Color(SHEET,.828),weight+3.14,true)
	draw_polyline(drawpoints,tone,weight,true)
	for j in range(1,drawpoints.size()-1):
		draw_circle(drawpoints[j],weight*.704,tone,true,-1.,true)


func block_mark(bounds:Array,clay:bool,room:bool)->void:
	var top:Rect2=grid.extent(bounds)
	top=Rect2(pin(top.position),top.size*SCALE).grow(-2.4)
	var stroke:=Color("614432") if clay else Color("373e41")
	var wash_tint:=Color("bf9062") if clay else Color("7b7e77")
	if room: wash_tint=Color("b96c45") if clay else Color("737f7a")
	var lift:=Vector2(3.63,-7.1)
	draw_rect(top,Color(SEPIA,.56))
	top.position+=lift
	draw_rect(top,wash_tint)
	draw_rect(top,stroke,false,2.3,true)
	var a:=top.position
	var e:=top.end
	if clay:
		draw_rect(top.grow(-5.6),Color(SEPIA,.67),false,1.74,true)
		draw_rect(Rect2(a+Vector2(8.,9.),Vector2(top.size.x*.71,3.1)),Color(SHEET,.682))
		draw_rect(Rect2(a+top.size*Vector2(.59,.35),top.size*Vector2(.237,.224)),Color(SEPIA,.339))
		for j in range(1,int(top.size.y/5.5)):
			draw_line(Vector2(a.x-1,a.y+j*5.5),Vector2(a.x-3.3,a.y+j*5.5+3.31),stroke,1.33,true)
	else:
		var south:=Vector2(.0,top.size.y*.524)
		var ridge:=a+south+Vector2(top.size.x*.183,0)
		var end:=e-south-Vector2(top.size.x*.183,0)
		draw_colored_polygon(PackedVector2Array([a,Vector2(e.x,a.y),end,ridge]),Color(SEPIA,.236))
		for at in [a,Vector2(a.x,e.y)]: draw_line(at,ridge,stroke,2.2,true)
		for at in [e,Vector2(e.x,a.y)]: draw_line(at,end,stroke,2.2,true)
		var n:=maxi(6,int(top.size.x/6.8))
		for i in range(1,n):
			var step:=i/float(n)
			var m:=ridge.lerp(end,step)
			var along:float=a.lerp(e,step).x
			draw_line(m,Vector2(along,a.y),Color(stroke,.72),1.,true)
			draw_line(m,Vector2(along,e.y),Color(stroke,.61),1.34,true)
		draw_line(ridge,end,stroke,3.7,true)
	if room:
		draw_rect(top.grow(1.78),Color(SEAL,.72),false,2.81,true)


func ridge_at(p:Vector2,h:float)->void:
	var pts:=PackedVector2Array()
	for i in 13:
		var t:=float(i)/12.
		var brush:float=absf(t-.5)*2.
		var dry:=.877+.136*sin(float(i)*1.93+p.x)+.073*sin(p.y+i*3.1)
		pts.append(p+Vector2((t-.5)*2.231*h,-h*dry*(1.-brush)))
	draw_colored_polygon(pts,Color("987659",.647))
	draw_polyline(pts,Color(SEPIA,.798),1.946,true)
	for k in range(2,7):
		draw_line(pts[k],p+Vector2((k-7.)*h*.188,-.023*h),Color(SEPIA,.45),1.393,true)
	draw_line(pts[1]+Vector2(-.39*h,3.),pts[11]+Vector2(.17*h,3.),Color(SEPIA,.541),1.41,true)


func marker(mark:Array)->void:
	var to:=pin(Vector2(mark[1],mark[2]))
	var p:=pin(Vector2(mark[3],mark[4]))
	var title_size:=25 if mark[0].length()<=2 else 27
	var w:float=title_size*mark[0].length()*.5+13.
	if p!=to:
		draw_line(to,p,Color(SHEET,.772),4.,true)
		draw_line(to,p,SEPIA,1.77,true)
		draw_circle(to,5.6,SEPIA,true,-1.,true)
		draw_circle(to,2.72,SHEET,true,-1.,true)
	var label:=Rect2(p-Vector2(w,21),Vector2(w*2.,42))
	draw_rect(label,Color("36291f",.972))
	draw_rect(label.grow(-2.4),Color(SHEET,.774),false,1.116,true)
	text_at(mark[0],p+Vector2(0,9),title_size,PAPER,title,.5,1.65,false)


func chart()->void:
	var scroll:=Rect2(315,88,1184,894)
	draw_rect(scroll.grow(7.),Color("211c14"))
	draw_rect(scroll,SHEET)
	draw_texture_rect(Paper,scroll,false,Color("b48e5c",.096))
	for i in 455:
		var p:=Vector2(339.+fposmod(i*118.726,1056.),115.+fposmod(i*27.162,838.))
		draw_line(p,p+Vector2(8.+65.*absf(cos(33.463*i)),sin(i*.91)*1.5),Color(SEPIA,.081),1.27,true)
	for j in range(6):
		var x:=scroll.position.x+scroll.size.x*j/6.
		draw_rect(Rect2(x,scroll.position.y,32,scroll.size.y),Color(SEPIA,.036))
		draw_rect(Rect2(x+2.,scroll.position.y,1.87,scroll.size.y),Color(SEPIA,.289))
		draw_rect(Rect2(x+4.,scroll.position.y,3.53,scroll.size.y),Color(PAPER,.176))
	for k in [-1,1]:
		var x:float=scroll.get_center().x+k*(scroll.size.x*.5+3.)
		draw_rect(Rect2(x-6,79,12,911),SILT)
		draw_rect(Rect2(x-1,79,6,911),SEPIA)
		for y in [73,984]: draw_rect(Rect2(x-10,y,20,13),GOLD)
	for d in [13.,19.]: draw_rect(scroll.grow(-d),Color(SEPIA,.841),false,2.2 if d<15. else 1.12,true)
	for m in [[398,243,39],[481,235,71],[566,225,43],[621,243,50],[682,239,34],[546,257,58],[443,268,29],
			[1102,872,54],[1183,859,81],[1248,883,49],[1133,886,62]]:
		ridge_at(Vector2(m[0],m[1]),m[2])
	for b in grid.map.blocks:
		if b[6]!="wall": continue
		var wall:Rect2=grid.extent(b)
		draw_rect(Rect2(pin(wall.position),wall.size*SCALE),Color("664b37"))
		var lip:=Rect2(pin(wall.position)+Vector2(2.,-3.28),wall.size*SCALE)
		draw_rect(lip.grow(-1.42),Color("9b714c"))
		draw_rect(lip,SEPIA,false,1.14,true)
	for row in grid.map.houses: block_mark(row,row[0]<.0,false)
	for key in grid.map.rooms:
		var row:Array=grid.map.rooms[key]
		block_mark(row,row[0]<.0,true)
	for lot in grid.map.lots:
		var box:Rect2=grid.extent(grid.map.lots[lot])
		if grid.inside(box.get_center())!="": continue
		var tile:=Rect2(pin(box.position),box.size*SCALE)
		draw_rect(tile,Color("81552e",.79))
		draw_rect(tile,SEPIA,false,1.712,true)
	for gate:Array in grid.map.gates:
		var door:Rect2=grid.extent(gate)
		var arc:=Rect2(pin(door.position),door.size*SCALE)
		draw_rect(arc,Color(SEAL,.714))
		draw_rect(arc.grow(2.),SEPIA,false,2.,true)
	for position_xy in [[14.9,-18.43],[-33.1,-9.3],[-41.2,7.1],[-28.8,-11.3]]:
		var p:=pin(grid.point(position_xy))
		for j in range(11):
			var off:=Vector2.from_angle(2.399*j)*sqrt(j)*3.6
			draw_circle(p+off,7.31,Color("485239",.739),true,-1.,true)
			draw_circle(p+off,7.31,Color(SEPIA,.371),false,1.14,true)
	if trail:
		for k in ["home","temple","inn","post"]:
			route(grid.map.roads[k],TEAL,4.173)
		route(grid.map.paths.short,SEAL,5.08)
	for item in TRACKS: marker(item)
	var rose:=Vector2(804.,190.)
	flower(rose,36.71,Color(SEPIA,.924))
	text_at("北",rose-Vector2(0,47),24,SEPIA,title,.5,.0,false)
	diamond(rose-Vector2(.0,29.),5.61,SEAL)
	var at:=pin(place)
	var direction:=Vector2(sin(bearing),cos(bearing))
	draw_circle(at,18.,SEAL,true,-1.,true)
	draw_circle(at,18.,PAPER,false,2.73,true)
	var tip:=PackedVector2Array([at+direction*32.,at+direction.rotated(2.42)*12.,at,at+direction.rotated(-2.42)*12.])
	draw_colored_polygon(tip,PAPER)
	vertical("碎叶舆图",Vector2(164,313),65,81,PAPER,title)
	seal(Vector2(164,676),"两城")
	text_at("所在",Vector2(1551,351),26,SAND,plain,.0,6.)
	text_at(district,Vector2(1551,407),33,GOLD,title)
	hairline(Vector2(1551,456),Vector2(1831,456),Color(SAND,.43))
	for j in 2:
		var y:=543.+j*65.
		draw_line(Vector2(1551,y-9),Vector2(1621,y-9),SEAL if j==0 else Color("679681"),6.,true)
		diamond(Vector2(1586,y-9),6.,GOLD)
		text_at("往花石庭" if j==0 else "访院入室",Vector2(1648,y),27,PAPER)
	text_at("行路示意",Vector2(1551,748),24,SAND)
	text_at("街巷可原路折返",Vector2(1551,794),24,SAND)
	var action:="隐去路线" if trail else "显示路线"
	text_at(("X  " if pad else "T  ")+action+("　　 B  合卷" if pad else "　　 Tab  合卷"),Vector2(960,1042),26,SAND,plain,.5)

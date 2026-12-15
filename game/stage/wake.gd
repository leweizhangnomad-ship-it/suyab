extends MeshInstance3D
## World-space silk, dust and broken ink traces. Lifetimes are fixed-step timestamps.
const Travel = preload("res://combat/travel.gd")
const Guard = preload("res://combat/keeper.gd")
const Pilot = preload("res://combat/pilgrim.gd")
const Bout = preload("res://combat/bout.gd")
const PAPER = preload("res://inputs/grain.png")
const TIP := Color(1.,.674,.154)
const CINDER := Color(.826,.24,.047)
const DUST := Color(.323,.237,.164)
const INK := Color(.016,.017,.023)
const FLASH := Color(1.,.868,.628)
const VERDIGRIS := Color(.28,.732,.811)
const VERMILION := Color(.968,.088,.031)
var surface := ImmediateMesh.new()
var brush := ShaderMaterial.new()
var motes := []
var bursts := []
var current := 0
var path_a := []
var path_b := []
var slip := []
var slip_tip := []
var prints := []
var cam_right := Vector3.RIGHT
var cam_up := Vector3.UP
var eye := Vector3.ZERO
var time := .0
var started := false
var random := RandomNumberGenerator.new()


func _init() -> void:
	mesh = surface
	brush.shader = preload("res://stage/brush.gdshader")
	brush.set_shader_parameter("paper",PAPER)
	brush.render_priority = 8
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-18,-1,-18),Vector3(36,14,36))
	random.seed = 3050
	for i in 97:
		motes.append(Vector4(random.randf()*20.,random.randf()*TAU,random.randf()*20.-10.,random.randf()))


func reset() -> void:
	bursts.clear()
	path_a.clear()
	path_b.clear()
	slip.clear()
	slip_tip.clear()
	prints.clear()
	surface.clear_surfaces()
	current = 0


func mark(sim:Bout,city) -> void:
	if current!=sim.get_instance_id():
		reset()
		current = sim.get_instance_id()
	var hero := sim.hero
	var boss := sim.boss
	var now := float(sim.frame)/60.
	# Record the ends of each stroke once per simulation step, including
	# the intermediate poses of a fast sweep on a slow display.
	var h: Vector3 = city.hero.point("Palm"+city.courier.arm_side,Vector3(.0,-.112,.044))
	var extend := Travel.world(hero.front(),.018)
	note(path_a,now,h-extend*.141,h+extend*.273+Vector3.UP*.117,city.courier.acting)
	var b: Vector3 = city.giant.point("Palm"+city.warden.hand,Vector3(0,-.306,.073))
	var fore: Vector3 = city.giant.point("Lower"+city.warden.hand)
	var normal := (b-fore).normalized()
	note(path_b,now,b-normal*.447,b+normal*.306,city.warden.active)
	if hero.action==Pilot.ROLL:
		var strength := smoothstep(2.,7.,hero.age)*(1.-smoothstep(15.,21.,hero.age))
		var belt: Vector3 = city.hero.point("Trunk")
		var scarf: Vector3 = city.hero.point("SilkTie")
		var side := Travel.world(Travel.right(hero.roll_dir))
		note(slip,now,belt-side*.087,belt+side*.093+Vector3.UP*.094,.32*strength)
		note(slip_tip,now,scarf-side*.063,scarf+side*.042+Vector3.UP*.051,.61*strength)
	var up := .0
	for tag in sim.signals:
		var origin := hero.pos
		var energy := 1.
		match tag:
			&"foot":
				energy = .29
			&"tread":
				origin = boss.pos
				energy = .58
			&"roll":
				energy = .7
			&"land":
				origin = sim.trace if boss.move_id==Guard.SEAL else boss.pos+boss.front()*.862
				energy = 1.8 if boss.move_id==Guard.SEAL else .756
			&"strike":
				origin = sim.contact
				origin = origin.lerp(Vector2(h.x,h.z),.61)
				up = clampf(h.y,1.09,1.68)
				energy = 1.096 if hero.sequence==2 else .841
			&"hurt":
				up = .945
				energy = 1.35
			&"evaded":
				up = .71
			&"victory":
				origin = boss.pos
				up = 2.731
				energy = 2.02
			_: continue
		if tag==&"tread" or tag==&"foot":
			var big := tag==&"tread"
			var feet = sim.treads if big else sim.steps
			var rig = city.giant if big else city.hero
			var foot: Vector3 = rig.point("Foot"+("L" if feet.next==0 else "R"))
			origin = Vector2(foot.x,foot.z)
			prints.append([now,Travel.world(origin,.039),Travel.world(boss.front() if big else hero.front()),big])
		bursts.append([now,tag,Travel.world(origin,up+.046),energy,sim.frame])
		up = .0
	if not sim.stopped and boss.action==Guard.CAST and boss.move_id==Guard.RUSH and boss.age in [49,53,57,61,65]:
		bursts.append([now,&"tread",Travel.world(boss.pos,.054),.966,sim.frame])
	if not sim.stopped and hero.action==Pilot.ROLL and hero.age in [6,12,18,24]:
		bursts.append([now,&"foot",Travel.world(hero.pos,.054),.45,sim.frame])
	while bursts.size()>24: bursts.pop_front()
	while prints.size()>22: prints.pop_front()


func note(track:Array, now:float, a:Vector3, b:Vector3, strength:float) -> void:
	if strength<=.009: return
	if not track.is_empty() and now-track[-1][0]>.087: track.clear()
	track.append([now,a,b,strength])
	if track.size()>16: track.pop_front()


func vertex(v:Vector3,uv:Vector2,mode:Vector2,tint:Color) -> void:
	surface.surface_set_uv(uv)
	surface.surface_set_uv2(mode)
	surface.surface_set_color(tint)
	surface.surface_add_vertex(v)


func strip(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,end:Color,
		kind:=.0,lum:=1.) -> void:
	if not started:
		surface.surface_begin(Mesh.PRIMITIVE_TRIANGLES,brush)
		started = true
	var mode := Vector2(kind,lum)
	vertex(a,Vector2(0,0),mode,col)
	vertex(b,Vector2(0,1),mode,col)
	vertex(c,Vector2(1,1),mode,end)
	vertex(c,Vector2(1,1),mode,end)
	vertex(d,Vector2(1,0),mode,end)
	vertex(a,Vector2(0,0),mode,col)


func fleck(center:Vector3,span:Vector3,crosswise:Vector3,tone:Color,kind:=1.,lum:=1.) -> void:
	strip(center-span-crosswise,center-span+crosswise,center+span+crosswise,center+span-crosswise,tone,tone,kind,lum)


func dust(clock:float) -> void:
	for m:Vector4 in motes:
		var drift := clock*(.39+m.w*.616)+m.y
		var h := .13+4.93*m.w+.61*sin(drift*1.666)
		var point := Vector3(fposmod(m.x-clock*(1.34+m.w*1.134),20.)-10.,h,m.z+.811*sin(drift))
		var d2 := eye.distance_squared_to(point)
		if d2<3.3 or h<.03: continue
		var shimmer := smoothstep(.07,1.,sin(drift*2.+1.638))
		var opacity := clampf((d2-3.3)*.161,.0,1.)*smoothstep(10.,8.,absf(point.x))
		var bright := m.w>.354
		var tone := Color(TIP if bright else INK,opacity*(.36+shimmer*.57))
		var size := .011+.022*(1.-m.w)+.021*shimmer
		var axis := cam_right+cam_up*.37*sin(drift*4.)
		fleck(point,axis*size,cam_up*(.012+.006*cos(drift)),tone,3.,1.18+shimmer*2.)
		if bright and shimmer>.54:
			fleck(point,cam_right*.087,cam_up*.09,Color(CINDER,.154*shimmer*opacity),1.,1.3)


func shower(row:Array) -> void:
	var age: float = time-row[0]
	if age<.0: return
	var tag: StringName = row[1]
	var at: Vector3 = row[2]
	var boost: float = row[3]
	var seed_n: int = row[4]
	var dust_only := tag==&"roll" or tag==&"foot" or tag==&"tread"
	var burst := tag==&"land"
	var festive := tag==&"victory"
	var glancing := tag==&"evaded"
	var length := 1.77 if festive else (.69 if dust_only else (.89 if burst else .457))
	if age>=length: return
	var u := age/length
	var density := pow(1.-u,1.31)
	var size := 1.-exp(-4.61*u)
	random.seed = 392425+seed_n*13+int(boost*27.)
	if burst and boost>1. and age<.58:
		# The stone briefly blooms into three broken arcs after contact.
		# Use the damage centre recorded at commitment, never the viewer.
		var w := (1.-exp(-age*6.6))
		for petal in 3:
			var onset := petal*TAU/3.+.38*seed_n
			var radius := .34+1.64*w+.127*petal
			swipe(at,Vector3.RIGHT,Vector3.BACK,onset,1.72,radius,.132*(1.-w*.62),INK,.79*density)
			swipe(at+Vector3.UP*.013,Vector3.RIGHT,Vector3.BACK,onset+.267,1.23,
				radius+.096,.037*(1.-w*.38),TIP,.64*density)
	if glancing and age<.29:
		var radius := .39+.602*(1.-exp(-age*13.))
		swipe(at,cam_right,cam_up,-2.97+u,.982,radius,.064,VERDIGRIS,density*.72)
		swipe(at,cam_right,cam_up,.37+u,1.247,radius*.924,.038,VERDIGRIS,density*.81)
	if dust_only or burst:
		for i in (15 if burst else 6):
			var a := random.randf()*TAU
			var radius := (.096+.91*size*random.randf())*boost
			var point := at+Vector3(sin(a)*radius,size*.4*random.randf(),cos(a)*radius)
			var w := boost*(.174+random.randf()*.584)*(.23+size)
			var tint := Color(DUST if i%3 else INK,.336*density)
			fleck(point,cam_right*w,cam_up*w*.763,tint)
		if dust_only: return
	if not burst:
		var star := Color(VERDIGRIS if glancing else (CINDER if tag==&"hurt" else TIP),.86*density)
		fleck(at,cam_right*.525*boost,cam_up*.58*boost,star,1.,1.9)
		if age<.143:
			var flash := Color(FLASH if not glancing else VERDIGRIS,(1.-age/.143)*.885)
			fleck(at,(cam_right+cam_up*.563)*boost*.544,cam_up*.046,flash,2.,3.)
			fleck(at,(cam_right*.19-cam_up)*boost*.36,cam_right*.032,flash,2.,2.9)
	var grains := 68 if festive else (51 if burst else 28)
	for i in grains:
		var azimuth := random.randf()*TAU
		var force := random.randf_range(1.36,6.3)*boost
		var dir := Vector3(sin(azimuth),random.randf_range(.144,1.49) if burst else random.randf_range(-1.,1.21),cos(azimuth)).normalized()
		var origin := at
		if festive:
			origin += Vector3(dir.x,random.randf_range(-.76,.73),dir.z)
			dir.y = absf(dir.y)+.197
			force *= .37
		var velocity := dir*force
		var g := 6.61 if not festive else .76
		var center := origin+velocity*(1.-exp(-3.79*age))*.264+Vector3.DOWN*age*age*g
		if center.y<.035: continue
		var tint := TIP
		if glancing: tint = VERDIGRIS
		elif tag==&"hurt": tint = VERMILION if i%3 else FLASH
		elif i%4==0: tint = CINDER
		var trail := (velocity*exp(-3.79*age)+Vector3.DOWN*age*2.*g)*(.031 if not festive else .017)
		var axis := trail.normalized().cross(eye-center).normalized()
		var thick := random.randf_range(.005,.025)*boost
		var black := not festive and i%3==1
		if black:
			thick *= 1.458
			tint = INK
		var span := axis*thick
		strip(center-trail-span*.28,center-trail+span*.28,center+span,center-span,
			Color(tint,density*.441),Color(tint,minf(.99,density*1.47)),3.,1. if black else 2.83)


func swipe(center:Vector3,x:Vector3,y:Vector3,start:float,length:float,radius:float,width:float,
		tint:Color,opacity:float) -> void:
	var left := Vector3.ZERO
	var right := Vector3.ZERO
	for i in 18:
		var f := float(i)/17.
		var a := start+length*f
		var normal := x*cos(a)+y*sin(a)
		var r := radius*(1.+.037*sin(a*13.))+.049*f
		var w := width*maxf(.01,sin(f*PI))*(.841+.229*cos(5.*i))
		var p := center+normal*(r-w)
		var q := center+normal*(r+w)
		if i:
			var tone := Color(tint,opacity*(1.-f*.67))
			strip(left,right,q,p,tone,tone,0.,1.22)
		left = p
		right = q


func footprints() -> void:
	while not prints.is_empty() and time-prints[0][0]>1.59: prints.pop_front()
	for item in prints:
		var age: float = time-item[0]
		var shoe: Vector3 = item[1]
		var dir: Vector3 = item[2]
		var size := 1.91 if item[3] else 1.
		var side := dir.cross(Vector3.UP)
		var dissolve := 1.-smoothstep(.08,1.59,age)
		var ink := Color(INK,.46*dissolve)
		fleck(shoe+dir*.134*size,dir*.166*size,side*.112*size,ink,4.,.81)
		fleck(shoe-dir*.057*size,dir*.092*size,side*.087*size,ink,4.,.87)


func trail(track:Array, color:Color, duration:float, edge:=FLASH) -> void:
	while not track.is_empty() and time-track[0][0]>duration:
		track.pop_front()
	for i in range(1,track.size()):
		var p: Array = track[i-1]
		var q: Array = track[i]
		if q[0]-p[0]>.065 or p[1].distance_to(q[1])>1.96: continue
		var s := smoothstep(duration,.0,time-p[0])*float(p[3])
		var e := smoothstep(duration,.0,time-q[0])*float(q[3])
		var m: Vector3 = p[1].lerp(p[2],.847)
		var n: Vector3 = q[1].lerp(q[2],.847)
		var thin: Vector3 = p[1].lerp(p[2],.12)
		var thin2: Vector3 = q[1].lerp(q[2],.12)
		strip(p[1],m,n,q[1],Color(INK,.426*s),Color(INK,.614*e),0.,.71)
		strip(thin,p[2],q[2],thin2,Color(color,.283*s),Color(color,.418*e),0.,1.48)
		strip(m,p[2],q[2],n,Color(edge,.464*s),Color(edge,.677*e),2.,1.54)


func paint(sim:Bout, city, clock:float) -> void:
	time = clock
	eye = city.camera.position
	cam_up = city.camera.basis.y
	cam_right = city.camera.basis.x
	surface.clear_surfaces()
	started = false
	footprints()
	dust(clock)
	while not bursts.is_empty() and time-bursts[0][0]>1.8: bursts.pop_front()
	for e in bursts: shower(e)
	trail(path_a,VERMILION,.105)
	trail(path_b,TIP,.113)
	trail(slip,INK,.147,VERDIGRIS)
	trail(slip_tip,VERDIGRIS,.111,Color(.79,.827,.672))
	var b: Vector3 = city.giant.point("Palm"+city.warden.hand,Vector3(0,-.306,.073))
	if sim.boss.action==Guard.CAST and sim.boss.age<=sim.boss.impact_at:
		var charge := smoothstep(-28.,-2.,sim.boss.age-sim.boss.impact_at)
		if charge>.001:
			var core := Color(TIP,.4*charge)
			fleck(b,cam_right*.55,cam_up*.62,core,1.,2.38)
			fleck(b,cam_right*.29,cam_up*.073,core,2.,3.76)
	if started: surface.surface_end()

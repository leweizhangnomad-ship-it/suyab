extends RefCounted
## Local checks. Paths are authored in the project. No scripts are accepted at runtime.
const Walker = preload("res://quarter/traveller.gd")
const Walk = preload("res://quarter/walk.gd")
const Survey = preload("res://quarter/lanes.gd")
const HUD = preload("res://quarter/hud.gd")
const TRAVEL = preload("res://combat/travel.gd")
var fails := 0
var path_ticks := 0
var samples := 0
var app: Walk
const VIEWS := {
	"arrival":[-46,35,-46,12,.122,4.3],
	"cover":[-46,35,-46,12,.122,4.3],
	"help":[-46,35,-46,12,.122,4.3],
	"hill":[42,25.9,42,12,-.319,3.4],
	"plan":[-37,-7,-37,-21,.14,3.6],
	"grapes":[-45.8,27.,-41.7,26.,.074,2.72],
	"fruit":[-44.59,26.54,-42.13,26.52,.234,.1],
	"bread":[-45.8,21.8,-42.35,21.67,.179,.1],
	"cloth":[-45.,16.,-49.35,15.44,.061,.1],
	"cups":[-29,9.61,-28.68,6.26,.161,.1],
	"wagon":[-28.,10.84,-31.63,16.1,.061,.1],
	"loom":[-34.,-20.9,-29.,-21.57,.097,.1],
	"well":[-19.6,10.38,-22.72,14.3,.109,.1],
	"writing":[15.,6.67,15.,9.6,.218,.1],
	"broken":[32.,-17.13,32.,-15.,.353,.1],
	"stove":[-53.,24.4,-54.,28.,.165,.1],
	"inn":[-53.,22.5,-59.,20.5,.015,2.5],
	"market":[-40.1,11.,-15,8.1,.094,3.4],
	"courtyard":[-37,0,-37,-21,.095,3.8],
	"portico":[-37,-6.21,-37,-17,.06,3.8],
	"painting":[-37,-18,-37,-25,-.034,3.22],
	"cross":[-56.76,19.78,-59.1,19.78,-.11,.1],
	"nana":[-37,-19.64,-37,-25.12,-.189,.1],
	"clay":[25,-29.47,25,-35.91,-.309,.1],
	"door":[-14,4,-3,4,-.018,4.6],
	"bend":[0,3.1,1.,-8.2,-.027,3.36],
	"street":[8.7,-5.2,27,-5.9,.026,3.5],
	"post":[15,4,16,10,.05,3.7],
	"temple":[24.,-12.9,25,-31.,-.113,4.15],
	"court":[35.6,-17.7,20,-22.4,-.037,3.8],
	"tiles":[31.55,-17.36,32,-14,.129,2.71],
	"incision":[32.5,-16.24,32.69,-14.9,.597,.1],
	"vine":[-35.14,-6.16,-31.64,-10.24,-.089,.1],
	"tree":[20.11,-15.11,14.9,-18.43,-.287,2.6],
	"altar":[25,-26.4,25,-36.8,-.092,3.44],
	"lane":[40.6,4.6,42.2,31,.094,4.3],
	"omen":[42,19.5,42,33,.281,4.1],
	"robe":[42,22.61,41,28,.557,.1],
	"blue_hour":[42,15.8,42,33,.124,4.2],
	"leaving":[42,11.4,42,3,.081,3.9],
	"inn_door":[-52.7,22,-57.7,22,.086,3.4],
	"drift":[42,23.3,42,33,.224,4.2],
	"above":[42.44,25.7,42,31,.828,5.31],
	"end":[42,24.7,42,33,.055,4.2],
	"threshold":[42,29.2,42,33,.012,3.9],
	"pause":[23,-5.7,41,-7,.04,4.2],
	"greeting":[-44.9,26.58,-41.417,26.4,.082,.1],
	"clerk":[15.,5.87,16.81,8.151,.085,.1],
	"caravan":[-31.8,8.47,-31.35,13.3,-.045,.1],
	"gather":[-32.25,10.01,-29.93,12.84,.052,.1],
	"guest":[-55.61,20.38,-57.69,20.721,.023,.1],
	"work":[32.44,-16.97,32.239,-14.112,.116,.1],
	"bowl":[20.58,-16.11,20.68,-18.649,.052,.1],
}


func check(ok:bool, message:String) -> void:
	if ok: return
	fails += 1
	if fails < 18: push_error(message)


func walk_it(path:Array, slow:bool, reverse:bool, live:bool) -> void:
	var line := path.duplicate()
	if reverse: line.reverse()
	var grid := app.grid
	var pilot := app.hero if live else Walker.new(grid)
	var a := Survey.point(line[0])
	pilot.arrive(a,TRAVEL.angle(Survey.point(line[1])-a))
	var duration := 0
	var length := 0.
	for b in line.slice(1):
		var to := Survey.point(b)
		length += a.distance_to(to)
		var cap := ceili(a.distance_to(to)*46.)+90
		for tick in cap:
			var pos := pilot.person.pos
			if pos.distance_to(to)<.109: break
			pilot.compass = TRAVEL.angle(to-pos)
			pilot.walk(Vector2.DOWN,slow)
			if live and duration%3==0:
				app.present(1.,1./20.)
				check(app.camera.position.is_finite() and pilot.rig.root.position.is_finite(),"nonfinite transform")
			check(grid.clear(pilot.person.pos,grid.radius),"footprint collision at "+str(pos))
			duration += 1
		if pilot.person.pos.distance_to(to)>.12:
			check(false,"Could not reach "+str(to)+" from "+str(a)+" / "+str(pilot.person.pos))
			return
		a = to
	check(absf(length-pilot.distance)<length*.026,"Unexpected route deviation")
	path_ticks += duration
	print("PATH ", "reverse " if reverse else "outbound ", "slow " if slow else "quick ",
		"mesh " if live else "", snappedf(pilot.distance,.1)," m / ",snappedf(duration/60.,.01)," s")


func test_paths() -> void:
	var grid := app.grid
	for k in ["short","long"]:
		for reverse in [false,true]:
			for slow in [false,true]: walk_it(grid.map.paths[k],slow,reverse,false)
	for k in ["inn","post"]:
		for reverse in [false,true]: walk_it(grid.map.roads[k],true,reverse,false)
	walk_it(grid.map.paths.long,false,false,true)
	app.present(1.,.0)
	check(app.ui.threshold, "Door prompt not reachable")
	var rng := RandomNumberGenerator.new()
	rng.seed = 923195
	var walker := Walker.new(grid)
	for id in grid.map.roads:
		for p in grid.map.roads[id]:
			var at := Survey.point(p)
			for jitter in 10:
				var delta := Vector2.from_angle(rng.randf_range(0,TAU))*rng.randf_range(1.,13.)
				var site := grid.sweep(at,delta,grid.radius)
				check(grid.clear(site,grid.radius),"Travel collided at "+str(site))
				walker.arrive(site,0.)
				for i in 20:
					walker.compass = i*TAU/20.
					walker.pitch = rng.randf_range(-.835,1.01)
					walker.goal = rng.randf_range(1.68,5.93)
					walker.place(app.camera,1.,.25)
					var eye := app.camera.position
					check(eye.y>.249,"Below grade")
					for j: int in grid.air[Survey.region(site)]:
						var box: AABB = grid.blocks[j]
						check(not box.grow(-.015).has_point(eye),"Trapped camera at "+str(eye))
					samples += 1
	app.command(KEY_TAB)
	check(app.frozen and app.ui.page==HUD.GUIDE,"Map pause")
	app.command(KEY_ESCAPE)
	check(not app.frozen,"Map return")
	app.command(KEY_ESCAPE)
	app.command(KEY_TAB)
	app.command(KEY_TAB)
	check(app.frozen and app.ui.page==HUD.BREAK,"Pause nested map")
	app.command(KEY_ESCAPE)
	print("WALK ticks=",path_ticks," camera=",samples," failures=",fails)


func test_people() -> void:
	var count:=0
	var contact:=.0
	for key:String in app.citizens.roster:
		var pose=app.citizens.roster[key]
		check(pose.skeleton.get_bone_count()==26,key+" skeleton count")
		for tick in range(240):
			var t:=tick/60.
			var walk:=smoothstep(1.6,2.4,t)
			var wave:=maxf(.0,sin(t*PI*.5))
			pose.animate(t,t*TAU*1.09,walk,sin(2.*t),wave,wave)
			contact=maxf(contact,pose.contact)
			for k in pose.bone:
				var global:Transform3D=pose.bone[k]
				check(global.is_finite() and is_equal_approx(global.basis.determinant(),1.),"non-rigid "+key+" "+k)
				count+=1
			for side in ["L","R"]:
				var ankle:Vector3=pose.bone["Foot"+side].origin
				check(ankle.y>.078 and ankle.y<.226,"ankle "+side+" "+key)
				var palm:Vector3=pose.bone["Wrist"+side].origin
				check(palm.y>.733 and palm.y<1.789,"hand "+side+" "+key)
	print("PEOPLE transforms=",count," max ankle miss=",contact," m")
	check(contact<.0001,"midstance error")
	contact=.0
	for key:String in app.citizens.pack:
		var animal=app.citizens.pack[key]
		check(animal.skeleton.get_bone_count()==22,key+" animal rig")
		for tick in 341:
			var t:=tick/30.
			animal.animal(t,animal.root.position+Vector3(4.*sin(t),.0,3.*cos(t*.7)))
			contact=maxf(contact,animal.contact)
			for k in animal.bone:
				var global:Transform3D=animal.bone[k]
				check(global.is_finite() and is_equal_approx(global.basis.determinant(),1.),"non-rigid "+key+" "+k)
	print("LIVESTOCK samples=1023 max miss=",contact," m")
	check(contact<.012,"ungrounded foot")


func exercise_crowd()->void:
	var people:=app.citizens
	var grid:=app.grid
	var far:=Vector2(42.,29.36)
	var min_gap:=INF
	var nearest:=""
	var closest:=INF
	var max_step:=.0
	var min_peers:=INF
	var near_peers:=""
	var signals:=[]
	var stops:=0
	var previous:=far
	var last_time:=-512
	var turns:=0
	var loop:Array=grid.map.paths.long.duplicate()
	loop.reverse()
	loop.append_array(grid.map.paths.short.slice(1))
	for walker in people.people:
		if walker.fixed: continue
		var before:=walker.anchor
		for target:Array in walker.points:
			var dest:=Survey.point(target)
			for n in 81:
				var here:=before.lerp(dest,n/80.)
				if not grid.clear(here,walker.SIZE):
					check(false,"Errand collides "+walker.id+" "+str(here))
					break
			before=dest
	var pos:=far
	var k:=1
	var travel:=Vector2.ZERO
	var holding:=0
	for tick in range(15480):
		# Hold at the outer gate for one unperturbed cycle, then walk twice
		# between forecourt and market, including pauses and quick reversals.
		if tick>5292 and holding<=0:
			var dest:=Survey.point(loop[k])
			pos=pos.move_toward(dest,.062)
			if pos.is_equal_approx(dest):
				k+=1
				if k%7==0: holding=108
				if k==loop.size():
					k=1
					turns+=1
		holding-=1
		travel=(pos-previous)*60.
		var num:=people.census
		people.step(pos,travel,TRAVEL.angle(travel))
		if tick==5291: check(people.census==0,"Market speech leaked to gate")
		if num<people.census:
			signals.append(people.speaker.id)
			check(tick-last_time>=300,"concurrent barks")
			last_time=tick
		for person in people.people:
			if not person.fixed:
				check(grid.clear(person.position,person.SIZE),person.id+" body clipped")
			if tick==5291:
				print("BEFORE ",person.id," laps=",person.laps," reach=",snappedf(person.distance,.01),
					" now=",person.position," ideal=",person.nominal)
			var gap:=pos.distance_to(person.position)
			if gap<min_gap:
				nearest=person.id+" "+str(pos)
				min_gap=gap
			if gap<.424: stops+=1
			var step:=person.position.distance_to(person.last)
			max_step=maxf(max_step,step)
			for other in people.people:
				if other.index<=person.index: continue
				var d:=other.position.distance_to(person.position)
				if d<min_peers:
					min_peers=d
					near_peers=person.id+" "+other.id+" "+str(person.position)
		previous=pos
	var yielded:=0
	for walker in people.people:
		if walker.points:
			check(walker.laps>0,"Never reached home "+walker.id+" "+str(walker.position)+" "+str(walker.nominal))
		yielded+=walker.yields
	print("YIELD ",yielded," loops=",turns," nearest=",min_gap," ",nearest," peers=",min_peers," ",near_peers," warp=",max_step," touches=",stops)
	print("HELLO ",signals)
	check(yielded>5 and min_gap>.51 and min_peers>.478 and max_step<.139 and stops==0,"Yield bounds")
	check(turns>=1 and signals.size()>=7,"Not enough interaction")
	check(not people.within_earshot(people.by_role.fruiter,Vector2(-38.,26.)),"Voice through shop wall")


func encounters()->void:
	var people:=app.citizens
	var answers:={}
	for role:String in people.roster:
		people.reset_for_still()
		var target=people.by_role[role]
		var ok:=false
		for n in 120:
			var dist:=1.63+.384*(n/24)
			var here:Vector2=target.anchor+TRAVEL.ahead(target.yaw+(n%24)*TAU/24.)*dist
			if not app.grid.clear(here,.393) or not people.within_earshot(target,here): continue
			if not people.people.all(func(w):return w.position.distance_to(here)>.862): continue
			people.step(here,Vector2.ZERO,TRAVEL.angle(target.anchor-here),true)
			if people.speaker!=target: continue
			for i in 43: people.step(here,Vector2.ZERO,TRAVEL.angle(target.anchor-here),true)
			ok=target.gesture>.795 and people.fade>.9
			if ok:
				answers[people.words]=role
				break
		check(ok,"Missing first response "+role)
		for line in people.Day.LINES[role].slice(1):
			check(line.length()>=6 and line.length()<=25,"Line length "+role)
	check(answers.size()==15,"Reused caption")
	people.reset_for_still()
	var still:=Vector2(-44.59,26.54)
	var visits:=0
	for j in 2394:
		people.step(still,Vector2.ZERO,PI*.5,true)
		visits=people.by_role.fruiter.line
	check(visits==1,"Stationary repeat")
	for j in 12: people.step(Vector2(-46,36),Vector2.ZERO,PI*.5,true)
	for j in 360: people.step(still,Vector2.ZERO,PI*.5,true)
	check(people.by_role.fruiter.line==2,"Return visit")
	app.command(KEY_TAB)
	var before:float=app.hero.elapsed
	var pos:Vector2=people.by_role.monk.position
	for j in 60: app._physics_process(1./60.)
	check(app.frozen and app.hero.elapsed==before and people.by_role.monk.position==pos,"Clock during map")
	app.command(KEY_ESCAPE)
	check(not app.frozen,"Map failed to close")
	print("ENCOUNTERS speakers=",answers.size()," repeat=",visits-1," returns=",people.by_role.fruiter.line-1)


func daylight()->void:
	var rig=app.paint
	check(rig.portals.size()==4 and rig.halls.size()==4,"Skylight count")
	for index in 4:
		var opening:Vector4=rig.portals[index]
		var bounds:Vector4=rig.halls[index]
		var normal:=Vector2(opening.z,opening.w)
		var center:=Vector2(opening.x,opening.y)
		check(normal.length_squared()==1. and bounds.x>1. and bounds.y>2.,"Door orientation or size")
		check(app.grid.inside(center-normal*1.)!="" and app.grid.inside(center+normal*1.)=="","Door faces outside")
	for light in rig.characters.traveller:
		check(light.layers==2 and light.material_overlay==null,"Cloth receives town light")
	for quality in [true,false]:
		app.quality(quality)
		check(rig.env.ssao_enabled!=quality,"Quality inversion")
		var reference:=Vector2(rig.day.light_energy,rig.env.ambient_light_energy)
		var low:=reference
		for i in 201:
			var amount:float=app.town.dusk.eerie(Vector2(42.,5.+i*.11))
			rig.atmosphere(amount)
			var now:=Vector2(rig.day.light_energy,rig.env.ambient_light_energy)
			check(now.x<=low.x+.00001 and now.y<=low.y+.00001 and low.distance_to(now)<.045,"Street to gate")
			check(rig.edge_pass.visible==(amount>.024),"Veil range")
			low=now
		check(low.x<.2 and low.y<.6,"Firelight at gate")
		for i in 201:
			rig.atmosphere(app.town.dusk.eerie(Vector2(42.,27.-i*.11)))
		check(not rig.edge_pass.visible and reference.is_equal_approx(Vector2(rig.day.light_energy,rig.env.ambient_light_energy)),"Gate to street")
	print("DAYLIGHT 4 apertures, 2 qualities, 804 light states")

func sunset()->void:
	var d:=app.town.dusk
	var old:=.0
	for i in 161:
		var h:=d.eerie(Vector2(42.,(i-20)*.25))
		check(h>=old and h>=.0 and h<=1.,"Sky gradient")
		old=h
	for key in app.grid.map.rooms:
		var rect:=app.grid.extent(app.grid.map.rooms[key])
		for place in [rect.position,rect.end,rect.get_center()]:
			check(d.eerie(place)==.0,"Shadow leaked into "+key)
	for key in ["arrival","door","temple","altar","greeting","nana","cross","post","market"]:
		var shot:Array=VIEWS[key]
		check(d.eerie(Survey.point(shot))==.0,"Shadow reached "+key)
	var pos:=Vector3(42.,.0,23.4)
	var stride:=.0
	for hz in [24,30,60,120]:
		d.advance(.0,Vector3.ZERO)
		d.advance(.0,pos)
		for frame in range(1,hz*2+1): d.advance(float(frame)/hz,pos)
		check(d.shadow.y>24.79 and d.shadow.y<25.04,"No separation")
		if stride>.0: check(is_equal_approx(stride,d.step),"Display dependent gait")
		stride=d.step
		var still:=d.shadow
		for i in 146: d.advance(2.,pos)
		check(still==d.shadow,"Wander during pause")
	d.advance(3.,Vector3(-46.,.0,35.))
	check(d.shadow.w==.0 and d.lead==.0,"Still near gate")
	check(d.counts.size()==11 and d.indices.size()==6*d.origins.size()/4,"Wind geometry")
	print("DUSK ",d.counts," figures=",d.indices.size()/6," stride=",stride)


func sound_check()->void:
	var mix:=app.audio
	check(mix.bank.size()==14 and mix.loops.size()==10,"Audio track count")
	for id:String in mix.bank:
		var stream:AudioStreamWAV=mix.bank[id]
		check(stream.mix_rate==48000 and stream.stereo and stream.format==AudioStreamWAV.FORMAT_16_BITS,id+" wave format")
		check((stream.loop_mode==AudioStreamWAV.LOOP_FORWARD)==(id in mix.loops),id+" loop")
		if id in mix.loops: check(stream.loop_end==roundi(stream.get_length()*48000.),"Loop region")
	for id:String in mix.FIELD:
		var loc:Array=mix.FIELD[id]
		var centre:=Vector2(loc[0],loc[2])
		var local:float=mix.mix_for(centre,.0)[id]
		var distant:float=mix.mix_for(centre+Vector2(59.,.0),.0)[id]
		check(local>.415 and distant==.0,"Field "+id+" "+str(local))
	var hot:=mix.mix_for(Vector2(-54.,26.),.0)
	var cold:=mix.mix_for(Vector2(-49.,26.),.0)
	var gate:=mix.mix_for(Vector2(42.,29.76),.0)
	check(hot.kettle>cold.kettle*4. and cold.stalls>hot.stalls*3.,"Through doorway")
	check(gate.trace>.68 and gate.passage<.05 and gate.stalls==.0 and gate.vesper==.0,"Door mix")
	mix.desk=true
	var title:=mix.mix_for(Vector2(42.,29.76),.0)
	check(title.trace==.0 and title==mix.mix_for(app.grid.origin,.0),"Door mix leaked to title")
	mix.desk=false
	for name in ["arrival","clerk","temple"]:
		arrange(name)
		var count:=mix.step_count
		for tick in 83:
			app.hero.step(Vector2(.0,-1.),true)
			mix.landing(app.hero)
			mix.landing(app.hero)
		check(mix.step_count-count in [5,6],"Double boot "+name)
		print("STEP ",name," ",mix.last_kind," ",mix.step_count-count)
	check(mix.floor_at(Vector2(-54.,26.))=="rush" and mix.floor_at(Vector2(0.,3.))=="slab","Floor")
	app.command(KEY_M)
	var previous:=mix.step_count
	for i in 73:
		app.hero.step(Vector2(.0,1.),true)
		mix.landing(app.hero)
	check(mix.muted and mix.step_count==previous,"Mute")
	app.command(KEY_M)
	check(not mix.muted,"Playback resume")
	print("SOUND 10 loops, 4 cues. Kettle inside/outside ",hot.kettle," ",cold.kettle)


func arrange(name:String) -> void:
	app.citizens.reset_for_still()
	var shot: Array = VIEWS[name]
	var hero := app.hero
	var a := Vector2(shot[0],shot[1])
	var b := Vector2(shot[2],shot[3])
	check(app.grid.clear(a,app.grid.radius),"Shot origin inside a prop "+name)
	hero.goal = shot[5]
	hero.arrive(a,TRAVEL.angle(b-a))
	hero.pitch = shot[4]
	hero.aim = shot[5]<1.
	hero.span = hero.goal
	hero.lens = 39.6 if hero.aim else 56.
	app.open_page(HUD.GUIDE if name=="plan" else (HUD.BREAK if name=="pause" else HUD.ROAD))
	hero.aim = shot[5]<1.
	app.ui.quiet = name not in ["arrival","threshold"]
	app.ui.hints = 12.
	app.ui.district = ""
	for j in 35: hero.step(Vector2.ZERO,true)
	if name in ["greeting","clerk","gather","guest","work","bowl"]:
		app.ui.quiet=false
		var people:=app.citizens
		for j in 57:
			people.step(a,Vector2.ZERO,hero.compass,hero.aim)
			hero.step(Vector2.ZERO,true)
		var speakers:={"greeting":"fruiter","gather":"groom","guest":"lodger","clerk":"scribe","work":"tiler","bowl":"monk"}
		check(people.speaker!=null and people.speaker.id==speakers[name],"Misdirected caption "+name)
	if name in ["drift","robe"]:
		for tick in 107:
			hero.step(Vector2.ZERO,true)
			app.town.dusk.advance(hero.elapsed,TRAVEL.world(a))
	if name in ["cover","help"]:
		app.open_page(HUD.TITLE)
		app.title_time=2.64
		if name=="help": app.open_page(HUD.HELP)
	app.present(1.,.59)


func run(street: Walk, argv: PackedStringArray) -> int:
	app = street
	if argv.size() < 2: return 2
	if argv[1] == "routes":
		test_paths()
	elif argv[1] == "people":
		test_people()
	elif argv[1] == "crowd":
		exercise_crowd()
	elif argv[1] == "encounters":
		encounters()
	elif argv[1] == "daylight":
		daylight()
	elif argv[1] == "dusk":
		sunset()
	elif argv[1] == "sounds":
		sound_check()
	elif argv[1]=="live":
		await preload("res://quarter/events.gd").new().exercise(self)
	elif argv[1] in ["flow","notes"]:
		preload("res://quarter/journey_check.gd").new().run(self,argv[1])
	elif argv[1]=="passage":
		preload("res://quarter/crossing.gd").new().run(self)
	else: return 2
	print("QUARTER CHECK ",fails," errors")
	return int(fails!=0)

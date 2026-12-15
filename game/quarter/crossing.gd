extends RefCounted
## Walk one continuous path through the released controller and open the gate.
const T=preload("res://combat/travel.gd")
const Survey=preload("res://quarter/lanes.gd")
const Folio=preload("res://ui/folio.gd")
const HUD=preload("res://quarter/hud.gd")
const Bout=preload("res://combat/bout.gd")
var qa
var app
var owner
var traveller
var line:Array=[]
var next:=1
var tick:=0
var near:=100.
var greetings:=[]


func link(test)->void:
	qa=test
	app=test.app
	owner=app.get_parent()
	traveller=app.hero
	line=app.grid.map.paths.short.duplicate(true)
	# The validation route follows the trade street and stops at the temple.
	line.insert(9,[24.9,-5.35])
	line.insert(10,[24.9,-16.52])
	line.insert(11,[24.9,-21.81])
	line.insert(12,[24.9,-14.31])
	line.insert(13,[24.9,-5.35])
	next=1


func keyboard(key:Key)->void:
	var event:=InputEventKey.new()
	event.pressed=true
	event.physical_keycode=key
	if owner.playing: owner.court._input(event)
	else: app._input(event)
	event.pressed=false
	if owner.playing: owner.court._input(event)
	else: app._input(event)


func turn()->void:
	var i:=0
	while owner.switching and i<135:
		i+=1
		owner.fade(1./30.)
		if owner.playing:
			owner.court.present(1.,1./30.)
		else: app.present(1.,1./30.)
	qa.check(not owner.switching,"Hung entering "+owner.through)


func walk()->void:
	# No location reset, direct transform or free camera between doors.
	var dest:=Survey.point(line[next])
	var here:Vector2=traveller.person.pos
	var delta:=dest-here
	var angle:=T.angle(delta)
	var pan:=clampf(angle_difference(angle,traveller.compass)*7.,-1.,1.)
	if delta.length()>.454 and next<line.size()-1 and delta.length()<2.67:
		var after:=Survey.point(line[next+1])-dest
		var bias:=lerp_angle(angle,T.angle(after),(1.-smoothstep(.451,2.67,delta.length()))*.697)
		pan=clampf(angle_difference(bias,traveller.compass)*7.,-1.,1.)
	var desired_y:=.106 if next<9 else -.051 if next<=11 else .119
	var y:float=clampf((desired_y-traveller.pitch)*4.,-.34,.34)
	var adjusted:float=traveller.compass-pan*2.26/60.
	var forward:=T.ahead(adjusted)
	var side:=T.right(forward)
	var command:=Vector2(delta.dot(side),delta.dot(forward)).normalized()
	var before:int=app.citizens.census
	var slow:=delta.length()<.58 or next in [10,11] or here.y>24. and here.x>35.
	app.steer(command,slow,Vector2(pan,y))
	if before!=app.citizens.census: greetings.append(app.citizens.speaker.id)
	for npc in app.citizens.people: near=minf(near,npc.position.distance_to(traveller.person.pos))
	qa.check(app.grid.clear(traveller.person.pos,app.grid.radius),"Walked into wall")
	if dest.distance_to(traveller.person.pos)<.118: next+=1
	tick+=1


func run(test)->void:
	link(test)
	app.open_page(HUD.TITLE)
	for i in 63: app._physics_process(1./60.)
	app.present(1.,1.)
	keyboard(KEY_ENTER)
	turn()
	qa.check(app.journey and app.shown,"No traveller")
	while next<line.size() and tick<6640:
		for k in 3:
			if next<line.size(): walk()
		app.present(1.,3./60.)
	for j in 36:
		app.steer(Vector2.ZERO,false)
		app.present(1.,1./60.)
	print("TRIP step=",tick," target=",next,"/",line.size()," dist=",traveller.distance," gap=",near," greeted=",greetings)
	qa.check(next==line.size() and app.ui.threshold and near>.531,"Unfinished "+str(traveller.person.pos))
	qa.check(greetings.size()>=4,"Empty market")
	if not app.ui.threshold: return
	var still:float=traveller.elapsed
	keyboard(KEY_E)
	turn()
	qa.check(owner.playing,"No court")
	if not owner.playing: return
	var c=owner.court
	for i in 55:
		c._physics_process(1./60.)
		c.present(1.,1./60.)
	keyboard(KEY_ESCAPE)
	qa.check(c.ui.page==Folio.PAUSE and c.frozen,"Could not pause")
	for k in 3: keyboard(KEY_DOWN)
	qa.check(c.ui.options[c.ui.focus]=="town","No return in pause")
	c.present(1.,.12)
	keyboard(KEY_ESCAPE)
	while c.ui.page==Folio.PLAY and c.fight.elapsed<819:
		c._physics_process(1./60.)
		c.present(1.,1./60.)
	c.present(1.,.55)
	qa.check(c.ui.page==Folio.END and c.fight.result==Bout.LOST,"No natural end")
	qa.check(traveller.elapsed==still and not app.shown,"Movement in hidden scene")
	for k in 2: keyboard(KEY_DOWN)
	qa.check(c.ui.options[c.ui.focus]=="town","No return")
	keyboard(KEY_ENTER)
	turn()
	app.present(1.,.2)
	qa.check(not owner.playing and not app.frozen and app.shown and not app.ui.threshold,"No return")
	qa.check(app.audio.muted==app.mute and c.bells.muted,"Wrong frame active")
	print("RETURN place=",traveller.person.pos," outcome=",c.fight.result," ticks=",c.fight.elapsed," no double input")

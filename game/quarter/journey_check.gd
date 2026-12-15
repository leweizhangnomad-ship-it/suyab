extends RefCounted
## Drive the real chapter owner and commands without a save file or system input.
const HUD=preload("res://quarter/hud.gd")
const Margins=preload("res://quarter/margins.gd")
const T=preload("res://combat/travel.gd")
const Survey=preload("res://quarter/lanes.gd")
const Folio=preload("res://ui/folio.gd")
const Bout=preload("res://combat/bout.gd")
const Touch=preload("res://combat/controls.gd")
const KEY_VIEWS:={
	"fruit":"grapes","bread":"grain","cross":"cross","stove":"stove","cloth":"cloth",
	"wagon":"camel","cups":"metal","well":"well","portico":"court","nana":"nana",
	"loom":"loom","door":"fold","writing":"writ","temple":"dayun","incision":"tiles",
	"clay":"clay","drift":"flower"
}
var qa
var app
var entry
var screen


func settle(on_road:bool)->void:
	qa.check(entry.switching,"No fade for "+str(screen.page))
	var age:=0
	var seen:=false
	while entry.switching and age<190:
		entry.fade(1./60.)
		if entry.veil.color.a>.994: seen=true
		age+=1
	qa.check(seen and age<190 and entry.veil.color.a<.001,"Fade coverage")
	qa.check(app.shown==on_road and entry.playing!=on_road,"Scene activity")
	if entry.court:
		var c=entry.court
		qa.check(c.engaged!=on_road and c.ui.visible!=on_road and app.ui.visible==on_road,"Scene overlap")
		qa.check((c.scene.target.render_target_update_mode==SubViewport.UPDATE_ALWAYS)!=on_road,"Dual renders")
		if on_road: qa.check(c.bells.muted,"Court not muted")
		else: qa.check(app.audio.muted and c.keys.pressed==0 and c.fight.elapsed==0,"Retained input")


func click(pos:Vector2)->void:
	var mouse:=InputEventMouseButton.new()
	mouse.pressed=true
	mouse.button_index=MOUSE_BUTTON_LEFT
	mouse.position=pos
	app._input(mouse)


func stick(key:JoyButton)->void:
	var pad:=InputEventJoypadButton.new()
	pad.pressed=true
	pad.button_index=key
	app._input(pad)


func annotations()->void:
	var found:=[]
	for key:String in KEY_VIEWS:
		qa.arrange(key)
		var item:String=KEY_VIEWS[key]
		var before:Vector3=app.camera.position
		var angle:Basis=app.camera.basis
		var lens:float=app.camera.fov
		qa.check(screen.near_item==item,"Expected "+item+" in "+key+", saw "+screen.near_item)
		var t:float=app.hero.elapsed
		app.command(KEY_E)
		for frame in 4:
			app._physics_process(1./60.)
			app.present(1.,1./60.)
		qa.check(screen.page==HUD.ITEM and screen.reading==item and app.hero.elapsed==t,"Read "+key)
		qa.check(before.is_equal_approx(app.camera.position) and angle.is_equal_approx(app.camera.basis)
			and is_equal_approx(lens,app.camera.fov),"Lens moved "+key)
		app.command(KEY_E)
		qa.check(screen.page==HUD.ROAD and not app.frozen,"Close "+key)
		if screen.reading==item: found.append(item)
		var row:Array=Margins.PAGES[item]
		for line in row[8].split("\n"):
			qa.check(screen.book.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,29).x<=653.,"Long line "+line)
	qa.check(found.size()==Margins.PAGES.size(),"Not all annotations reachable")
	print("READ visited=",found.size()," ",found)


func roundtrip()->void:
	app.open_page(HUD.TITLE)
	for j in 63: app._physics_process(1./60.)
	app.present(1.,1.)
	qa.check(not app.journey and not app.hero.rig.root.visible,"Title camera")
	qa.check(not entry.court.engaged and entry.court.bells.bed.all(func(stem):return not stem.playing),"Battle track on title")
	qa.check(screen.options.size()==5,"Main menu")
	stick(JOY_BUTTON_DPAD_UP)
	qa.check(screen.focus==4,"Gamepad menu wrap")
	stick(JOY_BUTTON_B)
	click(screen.point_for(3))
	qa.check(screen.page==HUD.HELP,"Help on click")
	app.command(KEY_ESCAPE)
	qa.check(screen.page==HUD.TITLE and screen.focus==3,"Remember help choice")
	app.command(KEY_ESCAPE)
	app.command(KEY_V)
	app.command(KEY_M)
	stick(JOY_BUTTON_A)
	app.command(KEY_ENTER)
	settle(true)
	qa.check(app.journey and app.hero.person.pos.distance_to(app.grid.origin)<.0001 and not app.frozen,"Entry")
	qa.check(app.audio.muted and app.reduced and screen.page==HUD.ROAD,"Entry controls")
	for j in 124:
		app.hero.step(Vector2.UP,true)
		app.citizens.step(app.hero.person.pos,app.hero.person.velocity,PI)
	app.present(1.,.2)
	var before:Vector2=app.hero.person.pos
	app.command(KEY_E)
	qa.check(not entry.switching,"Crossed from market")
	if screen.page==HUD.ITEM: app.command(KEY_ESCAPE)
	app.command(KEY_ESCAPE)
	stick(JOY_BUTTON_DPAD_DOWN)
	stick(JOY_BUTTON_A)
	qa.check(screen.page==HUD.GUIDE,"Map from pause")
	stick(JOY_BUTTON_X)
	qa.check(not screen.trail,"Hide route")
	app.command(KEY_T)
	app.command(KEY_TAB)
	qa.check(screen.page==HUD.BREAK and screen.focus==1,"Remember pause focus")
	click(screen.point_for(4))
	settle(true)
	qa.check(screen.page==HUD.TITLE and screen.continuing,"Return to title")
	app.command(KEY_ENTER)
	settle(true)
	qa.check(app.hero.person.pos==before,"Journey position lost")
	app.command(KEY_ESCAPE)
	click(screen.point_for(3))
	settle(true)
	qa.check(app.hero.person.pos==app.grid.origin,"Return to market")
	app.open_page(HUD.TITLE)
	click(screen.point_for(2))
	settle(false)
	var c=entry.court
	qa.check(c.fight.practice and c.ui.muted and c.bells.muted and c.scene.light,"Practice settings")
	c.common(KEY_M)
	c.common(KEY_V)
	c.common(KEY_ESCAPE)
	qa.check(c.ui.page==Folio.PAUSE,"Paused practice")
	c.ui.focus=c.ui.options.find("town")
	c.confirm()
	settle(true)
	qa.check(not app.reduced and not app.mute and not app.audio.muted and app.hero.person.pos==app.grid.origin,"Restore road")
	app.open_page(HUD.TITLE)
	click(screen.point_for(1))
	settle(false)
	qa.check(not c.fight.practice and not c.bells.muted,"Direct")
	c.common(KEY_H)
	c.common(KEY_ESCAPE)
	qa.check(c.ui.page==Folio.PLAY,"Duel help")
	c.common(KEY_ESCAPE)
	c.ui.focus=c.ui.options.find("home")
	c.confirm()
	settle(true)
	qa.check(screen.page==HUD.TITLE,"Title from court")
	app.command(KEY_ENTER)
	settle(true)
	qa.arrange("threshold")
	qa.check(screen.threshold and not entry.switching,"Automatic crossing")
	for tick in 77: app.hero.step(Vector2.UP,true)
	app.present(1.,.075)
	app.command(KEY_E)
	qa.check(not entry.switching,"Could not step back")
	if screen.page==HUD.ITEM: app.command(KEY_ESCAPE)
	qa.arrange("threshold")
	stick(JOY_BUTTON_A)
	settle(false)
	qa.check(entry.gate_trip and c.fight.rolls==0,"Rolled on entry")
	for i in 816:
		c.tick([Vector2.ZERO,0,Vector2.ZERO])
		if c.ui.page==Folio.END: break
	qa.check(c.ui.page==Folio.END and c.fight.result==Bout.LOST,"Ending")
	var time:int=c.fight.elapsed
	c.ui.focus=c.ui.options.find("review")
	c.confirm()
	qa.check(c.ui.replaying,"Replay")
	c.review_command(KEY_P)
	c.review_command(KEY_RIGHT)
	qa.check(c.fight.elapsed==1 and c.ui.hold_replay,"Single frame")
	c.review_command(KEY_ESCAPE)
	qa.check(c.fight.elapsed==time and c.ui.page==Folio.END,"Rejoin result")
	c.common(KEY_R)
	qa.check(c.fight.elapsed==0 and c.ui.page==Folio.PLAY,"Retry")
	c.common(KEY_ESCAPE)
	c.ui.focus=c.ui.options.find("town")
	c.confirm()
	settle(true)
	qa.check(not screen.threshold and screen.page==HUD.ROAD and app.hero.person.pos.y>24.,"Outside the gate")
	qa.check(app.grid.clear(app.hero.person.pos,app.grid.radius),"Gate return clipped")
	print("FLOW help / walk / map / resume / restart / training / direct / gate / end / replay / retry / return OK, result at ",time)


func run(owner,code:String)->void:
	qa=owner
	app=qa.app
	screen=app.ui
	entry=app.get_parent()
	if code=="notes": annotations()
	if code=="flow": roundtrip()

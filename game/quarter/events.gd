extends RefCounted
## Synthetic events go through Godot's Input singleton and the actual scene
## tree. Headless only. No system input is queried and battle saves stay off.
const HUD=preload("res://quarter/hud.gd")
const Folio=preload("res://ui/folio.gd")
var test
var app
var owner
var c
var tree:SceneTree


func send(input:InputEvent)->void:
	Input.parse_input_event(input)
	Input.flush_buffered_events()


func key(code:Key,pressed:bool)->void:
	var input:=InputEventKey.new()
	input.physical_keycode=code
	input.keycode=code
	input.pressed=pressed
	send(input)


func tap(code:Key)->void:
	key(code,true)
	key(code,false)


func right(pressed:bool)->void:
	var mouse:=InputEventMouseButton.new()
	mouse.pressed=pressed
	mouse.button_index=MOUSE_BUTTON_RIGHT
	send(mouse)


func pad(code:JoyButton)->void:
	for pressed in [true,false]:
		var button:=InputEventJoypadButton.new()
		button.button_index=code
		button.pressed=pressed
		send(button)


func advance(n:int)->void:
	for i in n: await tree.physics_frame


func fade(inside:bool)->bool:
	if not owner.switching: return false
	for i in 170:
		await tree.physics_frame
		if not owner.switching: break
	return not owner.switching and owner.playing==inside and app.shown!=inside and c.engaged==inside


func exercise(qa)->void:
	test=qa
	app=qa.app
	owner=app.get_parent()
	c=owner.court
	tree=app.get_tree()
	if DisplayServer.get_name()!="headless":
		test.check(false,"Headless test only")
		return
	owner.tests=false
	app.testing=false
	owner.set_process(true)
	app.active(true)
	app.open_page(HUD.TITLE)
	await advance(3)
	tap(KEY_ENTER)
	if not await fade(false):
		test.check(false,"Title event")
		return
	test.check(app.journey and not app.busy and not app.frozen,"Inactive after entry")
	key(KEY_W,true)
	await advance(68)
	tap(KEY_TAB)
	var stopped:float=app.hero.elapsed
	var at:Vector2=app.hero.person.pos
	await advance(9)
	key(KEY_W,false)
	test.check(app.ui.page==HUD.GUIDE and app.hero.elapsed==stopped,"Unpaused on map")
	test.check(at.y<31.41 and at.y>30.94,"Input did not move "+str(at))
	pad(JOY_BUTTON_X)
	test.check(not app.ui.trail and app.ui.pad,"Gamepad map command")
	pad(JOY_BUTTON_Y)
	test.check(not app.frozen and app.ui.pad,"Gamepad return")
	right(true)
	await advance(18)
	test.check(app.hero.aim and app.hero.hidden and app.hero.lens<41.,"Examine")
	right(false)
	await advance(21)
	test.check(not app.hero.aim and app.hero.rig.root.visible and app.hero.lens>55.,"Release")
	tap(KEY_M)
	test.check(app.mute and app.audio.muted,"Mute")
	app.get_window().focus_exited.emit()
	test.check(app.ui.page==HUD.BREAK,"Focus loss")
	app.get_window().focus_entered.emit()
	tap(KEY_ESCAPE)
	test.check(not app.frozen,"Focus return")
	test.arrange("threshold")
	tap(KEY_E)
	await advance(59)
	tap(KEY_J)
	tap(KEY_SPACE)
	if not await fade(true):
		test.check(false,"Gate event")
		return
	await advance(3)
	test.check(c.automated and c.ui.muted and c.fight.swings==0 and c.fight.rolls==0,"Input leak")
	test.check(not app.is_processing_input() and c.is_processing_input(),"Battle focus")
	tap(KEY_M)
	tap(KEY_J)
	await advance(10)
	test.check(c.fight.swings==1 and not c.ui.muted,"Attack or unmute")
	tap(KEY_ESCAPE)
	var clock:int=c.fight.elapsed
	await advance(6)
	test.check(c.ui.page==Folio.PAUSE and c.fight.elapsed==clock,"Battle pause")
	for n in 3: tap(KEY_DOWN)
	tap(KEY_ENTER)
	test.check(await fade(false),"Return event")
	test.check(app.is_processing_input() and not c.is_processing_input() and not app.mute,"Street focus")
	test.check(app.hero.person.pos.y>25. and not app.ui.threshold,"Outside court")
	print("LIVE title / WASD / map / pad / mouse / focus / mute / gate / strike / pause / return at ",at," bout=",clock)
	owner.tests=true
	app.testing=true

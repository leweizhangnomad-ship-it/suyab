extends Node
signal chapter(destination:String)
const Survey = preload("res://quarter/lanes.gd")
const Walker = preload("res://quarter/traveller.gd")
const HUD = preload("res://quarter/hud.gd")
var town := preload("res://quarter/scene.gd").new()
var citizens := preload("res://quarter/locals.gd").new()
var grid := Survey.new()
var hero := Walker.new(grid)
var ui := HUD.new()
var scene := Node3D.new()
var camera := Camera3D.new()
var paint := preload("res://quarter/daylight.gd").new()
var target := SubViewport.new()
var display := TextureRect.new()
var testing := false
var playback:=false
var reduced := false
var device := -1
var frozen := false
var back_page := HUD.ROAD
var is_aiming := false
var mute := false
var audio:=preload("res://quarter/market.gd").new()
var menu_axis:=.0
var shelf:=0
var title_time:=.0
var shown:=true
var busy:=false
var journey:=false


func _ready() -> void:
	get_window().min_size = Vector2i(800,450)
	target.own_world_3d = true
	target.audio_listener_enable_3d=true
	target.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	target.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	add_child(target)
	target.add_child(scene)
	display.texture = target.get_texture()
	display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(display)
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	camera.near = .081
	camera.far = 322.
	scene.add_child(camera)
	camera.make_current()
	var skin := hero.equip(scene)
	paint.survey(grid.map.rooms)
	paint.install(scene,camera,{"traveller":skin},hero.scarf)
	paint.echo.set_shader_parameter("intensity",0.)
	scene.add_child(town)
	town.setup(grid,paint)
	citizens.setup(town)
	scene.add_child(audio)
	audio.setup(grid,DisplayServer.get_name()=="headless" or (testing and not playback))
	ui.crowd=citizens
	ui.grid = grid
	add_child(ui)
	quality(false)
	get_window().focus_exited.connect(lost)
	Input.joy_connection_changed.connect(connection)
	open_page(HUD.ROAD if testing else HUD.TITLE)
	set_process(not testing)
	set_physics_process(not testing)
	set_process_input(not testing)
	hero.step(Vector2.ZERO,true)
	present(1.,0.)


func quality(fast:bool) -> void:
	reduced = fast
	ui.reduced=fast
	target.size = Vector2i(1280,720) if fast else Vector2i(1920,1080)
	target.msaa_3d = Viewport.MSAA_DISABLED if fast else Viewport.MSAA_2X
	paint.day.directional_shadow_max_distance = 39. if fast else 71.
	paint.day.light_angular_distance=.0 if fast else .33
	paint.env.ssao_enabled=not fast


func connection(id:int, connected:bool) -> void:
	if id == device and not connected:
		device = -1
		lost()


func lost() -> void:
	if shown and not busy and not testing and not frozen: open_page(HUD.BREAK)


func active(value:bool)->void:
	shown=value
	display.visible=value
	ui.visible=value
	target.render_target_update_mode=SubViewport.UPDATE_ALWAYS if value else SubViewport.UPDATE_DISABLED
	audio.silence(mute or not value)
	set_process_input(value and not testing)
	set_process(value and not testing)
	set_physics_process(value and not testing)


func arrival(gate:bool)->void:
	journey=true
	hero.goal=4.06 if gate else 4.15
	hero.span=hero.goal
	hero.arrive(Vector2(42.,25.886) if gate else grid.origin,PI)
	hero.aim=false
	hero.lens=56.
	hero.hidden=false
	ui.hints=3.11 if gate else 12.
	ui.district=""
	ui.threshold=false
	ui.near_item=""
	ui.quiet=false
	citizens.fade=.0
	citizens.speaker=null
	citizens.pause=1.28
	open_page(HUD.ROAD)
	hero.step(Vector2.ZERO,true)
	present(1.,.0)


func open_page(page:int) -> void:
	if page in [HUD.GUIDE,HUD.HELP,HUD.ITEM]:
		back_page=ui.page
		shelf=ui.focus
	if page==HUD.TITLE:
		title_time=.0
		ui.continuing=journey
	frozen = page != HUD.ROAD
	is_aiming = false
	if not frozen: hero.aim = false
	ui.show_page(page)
	audio.desk=title_view()
	if not testing and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if frozen else Input.MOUSE_MODE_CAPTURED


func title_view()->bool:
	return ui.page==HUD.TITLE or (ui.page==HUD.HELP and back_page==HUD.TITLE)


func back()->void:
	match ui.page:
		HUD.HELP,HUD.ITEM,HUD.GUIDE:
			open_page(back_page)
			ui.focus=shelf
		HUD.BREAK: open_page(HUD.ROAD)
		HUD.ROAD: open_page(HUD.BREAK)
		HUD.TITLE: ui.focus=0


func choose()->void:
	if ui.page==HUD.ROAD:
		if ui.threshold and ui.at_court(hero.person.pos):
			chapter.emit("gate")
		elif ui.near_item!="": open_page(HUD.ITEM)
		return
	if not ui.options: return
	var selected:String=ui.options[ui.focus]
	match selected:
		"back": back()
		"resume": open_page(HUD.ROAD)
		"help": open_page(HUD.HELP)
		"map": open_page(HUD.GUIDE)
		_: chapter.emit(selected)


func command(key:Key) -> void:
	if busy or not shown: return
	match key:
		KEY_ESCAPE,KEY_P: back()
		KEY_TAB:
			if ui.page==HUD.GUIDE: back()
			elif ui.page in [HUD.ROAD,HUD.BREAK]: open_page(HUD.GUIDE)
		KEY_T:
			if ui.page == HUD.GUIDE: ui.trail = not ui.trail
		KEY_F,KEY_F11:
			var w := get_window()
			w.mode = Window.MODE_WINDOWED if w.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN] else Window.MODE_FULLSCREEN
		KEY_V:
			quality(not reduced)
			ui.toast("流畅  ·  720p" if reduced else "清晰  ·  1080p")
		KEY_H:
			if ui.page==HUD.HELP: back()
			elif ui.page==HUD.ROAD: ui.quiet=not ui.quiet
			elif ui.page in [HUD.TITLE,HUD.BREAK]: open_page(HUD.HELP)
		KEY_M:
			mute = not mute
			ui.muted=mute
			ui.toast("声音已关闭" if mute else "声音已开启")
			audio.silence(mute)
		KEY_UP,KEY_W: ui.cycle(-1)
		KEY_DOWN,KEY_S: ui.cycle(1)
		KEY_SPACE,KEY_J:
			if frozen: choose()
		KEY_E,KEY_ENTER,KEY_KP_ENTER: choose()


func _input(event: InputEvent) -> void:
	if busy or not shown: return
	if event is InputEventKey and event.pressed and not event.echo:
		ui.pad = false
		command(event.physical_keycode if event.physical_keycode else event.keycode)
	elif event is InputEventJoypadButton and event.pressed:
		device = event.device
		ui.pad = true
		match event.button_index:
			JOY_BUTTON_A: command(KEY_E)
			JOY_BUTTON_B: command(KEY_ESCAPE)
			JOY_BUTTON_START: command(KEY_ENTER if ui.page==HUD.TITLE else KEY_ESCAPE)
			JOY_BUTTON_DPAD_UP: command(KEY_UP)
			JOY_BUTTON_DPAD_DOWN: command(KEY_DOWN)
			JOY_BUTTON_Y: command(KEY_TAB)
			JOY_BUTTON_X: command(KEY_T)
	elif event is InputEventJoypadMotion:
		if absf(event.axis_value)>.21:
			device = event.device
			ui.pad = true
		if event.axis==JOY_AXIS_LEFT_Y:
			if frozen and absf(menu_axis)<.56 and absf(event.axis_value)>=.56:
				ui.cycle(signi(roundi(event.axis_value)))
			menu_axis=event.axis_value
	elif frozen and (event is InputEventMouseMotion or event is InputEventMouseButton):
		if event is InputEventMouseMotion and event.relative.is_zero_approx(): return
		ui.pad=false
		var selected:=ui.select(event.position)
		if selected>=0: ui.focus=selected
		if event is InputEventMouseButton and event.pressed:
			match event.button_index:
				MOUSE_BUTTON_LEFT:
					if selected>=0: choose()
				MOUSE_BUTTON_RIGHT: back()
				MOUSE_BUTTON_WHEEL_UP: ui.cycle(-1)
				MOUSE_BUTTON_WHEEL_DOWN: ui.cycle(1)
	elif event is InputEventMouseMotion and not frozen:
		hero.look(event.screen_relative*(.00138 if hero.aim else .00233))
	elif event is InputEventMouseButton and not frozen:
		ui.pad = false
		if event.button_index==MOUSE_BUTTON_RIGHT: is_aiming = event.pressed
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			hero.goal = clampf(hero.goal+(.36 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -.36),1.65,5.95)


static func axis(neg:Key,pos:Key) -> float:
	return float(Input.is_physical_key_pressed(pos))-float(Input.is_physical_key_pressed(neg))


func stick(horizontal:JoyAxis,vertical:JoyAxis) -> Vector2:
	if device<0: return Vector2.ZERO
	var v := Vector2(Input.get_joy_axis(device,horizontal),Input.get_joy_axis(device,vertical))
	return v.normalized()*smoothstep(.15,1.,v.length())


func _physics_process(dt:float) -> void:
	if busy or not shown: return
	if title_view():
		title_time+=dt
		if not journey:
			citizens.step(Vector2(-46.,41.17),Vector2.ZERO,PI)
		return
	if frozen: return
	var controls := stick(JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y)
	var wish := Vector2(axis(KEY_A,KEY_D)+controls.x,axis(KEY_S,KEY_W)-controls.y)
	var slow := Input.is_key_pressed(KEY_SHIFT) or (device>=0 and Input.is_joy_button_pressed(device,JOY_BUTTON_LEFT_SHOULDER))
	var aim:=is_aiming or (device>=0 and Input.get_joy_axis(device,JOY_AXIS_TRIGGER_LEFT)>.35)
	var pan := Vector2(axis(KEY_LEFT,KEY_RIGHT),axis(KEY_UP,KEY_DOWN))+stick(JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y)
	steer(wish,slow,pan,aim,dt)


func steer(wish:Vector2,slow:bool,pan:=Vector2.ZERO,aim:=false,dt:=1./60.)->void:
	hero.aim=aim
	hero.look(pan*dt*(1.41 if hero.aim else 2.26))
	hero.walk(wish,slow or hero.aim)
	audio.landing(hero)
	citizens.step(hero.person.pos,hero.person.velocity,hero.compass,hero.aim)


func _process(dt:float) -> void:
	present(1. if frozen else Engine.get_physics_interpolation_fraction(),dt)


func present(f:float,dt:float) -> void:
	if title_view():
		cover(dt)
		return
	if ui.page==HUD.ITEM:
		audio.blend(hero,citizens.fade,true,dt)
		ui.update(hero,dt)
		return
	hero.place(camera,f,.0 if frozen else dt)
	town.advance(hero.elapsed,hero.rig.root.position)
	town.grounding(hero.rig)
	for pigment:ShaderMaterial in hero.scarf.pigments.values():
		pigment.set_shader_parameter("town_dye",.807-.249*town.dusk.hour)
	citizens.draw(hero.elapsed,hero.rig.root.position,camera.position,f)
	paint.far_field.position = camera.position
	paint.horizon.set_shader_parameter("minute",hero.elapsed*.44)
	audio.blend(hero,citizens.fade,frozen,dt)
	ui.update(hero,dt)


func cover(dt:float)->void:
	# A long, shallow crane movement above the inn and the old market.
	var t:=title_time
	camera.position=Vector3(-46.153+.946*sin(t*.107),3.876+.337*sin(t*.163),33.517+.668*cos(t*.171))
	camera.look_at(Vector3(-48.964,4.382,-.87+.361*cos(t*.14)))
	camera.fov=43.8
	var at:=Vector3(-46.,0.,35.)
	hero.rig.root.visible=false
	hero.scarf.visible=false
	town.advance(t,at)
	citizens.draw(t,at,camera.position,1.)
	paint.far_field.position=camera.position
	paint.horizon.set_shader_parameter("minute",t*.44)
	audio.blend(hero,.0,false,dt)
	ui.update(hero,dt)

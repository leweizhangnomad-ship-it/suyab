extends Node
signal chapter(destination:String)
## One live fixed-step bout at a time. Presentation never drives the rules.
const Bout = preload("res://combat/bout.gd")
const Controls = preload("res://combat/controls.gd")
const City = preload("res://stage/city.gd")
const Folio = preload("res://ui/folio.gd")
const Recorder = preload("res://combat/record.gd")
const Travel = preload("res://combat/travel.gd")
var scene := City.new()
var fight := Bout.new()
var keys := Controls.new()
var logbook := Recorder.new()
var debug := preload("res://ui/measure.gd").new()
var ui := Folio.new()
var bells := preload("res://sound/bells.gd").new()
var frozen := false
var guide_origin := Folio.TITLE
var guide_focus := 0
var automated := false
var diagnostics := false
var title_time := 0.
var device := -1
var pad_y := .0
var shake := .0
var phase := .0
var prior: Bout
var prior_log: Recorder
var replay := Recorder.new()
var second_half := false
var closing := false
var embedded:=false
var playback:=false
var scene_gain:=1.
var engaged:=true


func _ready() -> void:
	var argv := OS.get_cmdline_user_args()
	var trial := argv.size()>1 and argv[0]=="duel-test"
	if trial: automated = true
	scene.mount(self)
	ui.linked=embedded
	add_child(ui)
	add_child(debug)
	# The embedded scene is prepared with a completely idle sound bank.
	bells.simulate = embedded or automated or DisplayServer.get_name()=="headless"
	add_child(bells)
	debug.visible = false
	get_window().focus_exited.connect(focus_lost)
	if not embedded and (not automated or trial):
		get_tree().auto_accept_quit = false
		get_window().close_requested.connect(shutdown)
	Input.joy_connection_changed.connect(controller_change)
	home()
	present(1.,.0)
	if trial:
		var check := preload("res://proof.gd").new()
		shutdown(check.run(self,argv))


func shutdown(status:=0) -> void:
	if embedded:
		chapter.emit("quit")
		return
	if closing: return
	closing = true
	set_process_input(false)
	set_process(false)
	set_physics_process(false)
	var pending := bells.close()
	# Wait on actual playback retirement. Keep a bound if the OS device went away.
	if not pending.is_empty():
		var deadline := Time.get_ticks_msec()+950
		for step in 75:
			await get_tree().process_frame
			if not pending.any(func(item:WeakRef): return item.get_ref()!=null):
				break
			if Time.get_ticks_msec()>=deadline: break
	get_tree().quit(status)


func _exit_tree() -> void:
	if not closing: bells.close()


func active(value:bool)->void:
	engaged=value
	set_process(value and not automated)
	set_physics_process(value and not automated)
	set_process_input(value and not automated)
	scene.target.render_target_update_mode=SubViewport.UPDATE_ALWAYS if value else SubViewport.UPDATE_DISABLED
	ui.visible=value
	scene.display.visible=value
	debug.visible=value and diagnostics and ui.page==Folio.PLAY
	if value and embedded and bells.simulate and (not automated or playback) and DisplayServer.get_name()!="headless":
		bells.simulate=false
		for stem in bells.bed:
			stem.volume_db=-92.
			stem.play()
	bells.silence(not value or ui.muted)


func leave()->void:
	if embedded: chapter.emit("title")
	else: home()


func controller_change(id:int, connected:bool) -> void:
	if not engaged: return
	if not connected and (id==device or id==keys.pad):
		device = -1
		keys.pad = -1
		keys.uses_pad = false
		pad_y = .0
		if ui.replaying: pause_review(true)
		elif ui.page==Folio.PLAY and fight.result==Bout.LIVE: pause_play()


func focus_lost() -> void:
	if engaged and not closing and not automated and ui.page==Folio.PLAY and fight.result==Bout.LIVE:
		if ui.replaying:
			pause_review(true)
		else:
			pause_play()


func refresh_controls() -> void:
	keys.reset()
	frozen = ui.page in [Folio.PAUSE,Folio.NOTES] or ui.hold_replay
	bells.resting(frozen)
	debug.visible = ui.page==Folio.PLAY and diagnostics
	if diagnostics: ui.header = .0
	if not automated and DisplayServer.get_name()!="headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if ui.page==Folio.PLAY else Input.MOUSE_MODE_VISIBLE


func home() -> void:
	clear_review()
	bells.cancel()
	scene.wake.reset()
	fight = Bout.new()
	var pos_h := Vector2(-.902,2.267)
	var pos_g := Vector2(1.719,-1.319)
	fight.hero.pos = pos_h
	fight.hero.last = pos_h
	fight.boss.pos = pos_g
	fight.boss.last = pos_g
	fight.hero.yaw = 2.567
	fight.hero.old_yaw = fight.hero.yaw
	fight.boss.yaw = -.49
	fight.boss.old_yaw = fight.boss.yaw
	fight.steps = Bout.Stride.new(fight.hero,false)
	fight.treads = Bout.Stride.new(fight.boss,true)
	fight.boss.start_cast(fight.hero)
	fight.boss.age = 57
	title_time = .0
	logbook = Recorder.new()
	shake = .0
	ui.open(Folio.TITLE)
	refresh_controls()


func begin(training:=false,again:=false) -> void:
	clear_review()
	bells.cancel()
	scene.wake.reset()
	fight = Bout.new(training)
	logbook = Recorder.new()
	shake = .0
	phase = .0
	ui.start(training,again)
	refresh_controls()
	scene.pose(fight,1.,.0)


func clear_review() -> void:
	ui.replaying = false
	ui.review_events = []
	ui.half_speed = false
	ui.hold_replay = false
	second_half = false
	prior = null
	prior_log = null
	replay = Recorder.new()


func review() -> void:
	var completed := fight
	var archive := logbook
	begin(fight.practice,true)
	prior = completed
	prior_log = archive
	replay.inputs = archive.inputs
	ui.review_events = archive.events.filter(func(row:Dictionary): return row.event in ["evaded","strike","hurt"])
	ui.review_ticks = maxi(1,roundi(ui.last_time*60.))
	ui.replaying = true


func pause_review(value:bool) -> void:
	ui.hold_replay = value
	refresh_controls()


func single_step() -> void:
	if not ui.replaying: return
	if not ui.hold_replay: pause_review(true)
	tick(replay.next(fight.elapsed))
	if not ui.replaying: return
	# Present the exact fixed step, including the intentional hit stops.
	var stamp := float(fight.frame+1)/60.
	scene.pose(fight,1.,stamp)
	scene.wake.paint(fight,scene,stamp)
	if debug.visible: debug.diagnostic(fight,scene.camera)
	ui.present(fight,scene,.0)
	second_half = false


func return_to_result() -> void:
	fight = prior
	logbook = prior_log
	clear_review()
	bells.cancel()
	scene.wake.reset()
	shake = .0
	ui.open(Folio.END)
	ui.focus = 1
	refresh_controls()


func review_command(key:Key) -> bool:
	match key:
		KEY_ESCAPE: return_to_result()
		KEY_P,KEY_ENTER,KEY_KP_ENTER: pause_review(not ui.hold_replay)
		KEY_RIGHT,KEY_PERIOD: single_step()
		KEY_SPACE:
			ui.half_speed = not ui.half_speed
			second_half = false
		KEY_H: pass
		_: return false
	return true


func pause_play() -> void:
	ui.open(Folio.PAUSE)
	refresh_controls()


func resume_play() -> void:
	ui.open(Folio.PLAY)
	refresh_controls()


func help() -> void:
	guide_origin = ui.page
	guide_focus = ui.focus
	ui.open(Folio.NOTES)
	refresh_controls()


func back() -> void:
	match ui.page:
		Folio.PAUSE: resume_play()
		Folio.NOTES:
			ui.open(guide_origin)
			ui.focus = guide_focus
			refresh_controls()
		Folio.END: leave()
		Folio.PLAY:
			if fight.result==Bout.LIVE: pause_play()
			else: leave()


func confirm() -> void:
	if ui.options.is_empty(): return
	match ui.options[ui.focus]:
		"resume": resume_play()
		"duel": begin()
		"drill": begin(true)
		"again": begin(fight.practice,true)
		"review": review()
		"town": chapter.emit("town")
		"home": leave()
		"guide": help()
		"return": back()
		"quit": shutdown()
	if not closing and not frozen: bells.sound("signal")


func common(key:Key) -> bool:
	match key:
		KEY_ESCAPE:
			back()
		KEY_P:
			if ui.page in [Folio.PLAY,Folio.PAUSE]: back()
		KEY_R:
			if ui.page in [Folio.PLAY,Folio.PAUSE,Folio.END]: begin(fight.practice,true)
		KEY_G,KEY_F3:
			if ui.page==Folio.PLAY and fight.result==Bout.LIVE:
				diagnostics = not diagnostics
				debug.visible = diagnostics
				if diagnostics: ui.header = .0
		KEY_H:
			if ui.page==Folio.NOTES: back()
			elif ui.page!=Folio.END and fight.result==Bout.LIVE: help()
		KEY_F,KEY_F11:
			if get_window().mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]:
				get_window().mode = Window.MODE_WINDOWED
			else:
				get_window().mode = Window.MODE_FULLSCREEN
		KEY_M:
			ui.muted = not ui.muted
			bells.silence(ui.muted)
			bells.sound("signal")
			ui.announce("声音已关闭" if ui.muted else "声音已开启")
		KEY_V:
			scene.quality(not scene.light)
			ui.announce("流畅  ·  720p" if scene.light else "清晰  ·  1080p")
		KEY_ENTER,KEY_KP_ENTER:
			if ui.page==Folio.PLAY and fight.result!=Bout.LIVE:
				begin(fight.practice,true)
			else:
				confirm()
		_: return false
	return true


func _input(event:InputEvent) -> void:
	if event is InputEventKey:
		keys.uses_pad = false
		if event.echo: return
		var key := Controls.code(event)
		if event.pressed:
			if ui.replaying and review_command(key): return
			if common(key): return
			if ui.page!=Folio.PLAY:
				match key:
					KEY_UP,KEY_W: ui.move_focus(-1)
					KEY_DOWN,KEY_S: ui.move_focus(1)
					KEY_SPACE,KEY_J: confirm()
				return
	elif event is InputEventJoypadButton and event.pressed:
		device = event.device
		keys.uses_pad = true
		if ui.replaying:
			match event.button_index:
				JOY_BUTTON_B: return_to_result()
				JOY_BUTTON_A,JOY_BUTTON_START: pause_review(not ui.hold_replay)
				JOY_BUTTON_X: review_command(KEY_SPACE)
				JOY_BUTTON_DPAD_RIGHT: single_step()
			return
		if event.button_index==JOY_BUTTON_START:
			if ui.page==Folio.TITLE: confirm()
			else: back()
			return
		if ui.page!=Folio.PLAY:
			match event.button_index:
				JOY_BUTTON_DPAD_UP: ui.move_focus(-1)
				JOY_BUTTON_DPAD_DOWN: ui.move_focus(1)
				JOY_BUTTON_A: confirm()
				JOY_BUTTON_B: back()
			return
		if fight.result!=Bout.LIVE and event.button_index==JOY_BUTTON_A and fight.finish_age>=15:
			begin(fight.practice,true)
			return
	elif event is InputEventJoypadMotion and event.axis==JOY_AXIS_LEFT_Y:
		device = event.device
		if ui.page!=Folio.PLAY and absf(event.axis_value)>.59 and absf(pad_y)<.59:
			keys.uses_pad = true
			ui.move_focus(signi(roundi(event.axis_value)))
		pad_y = event.axis_value
	elif ui.page!=Folio.PLAY and (event is InputEventMouseButton or event is InputEventMouseMotion):
		if event is InputEventMouseButton and not event.pressed: return
		if event is InputEventMouseMotion and event.relative.is_zero_approx(): return
		var target := ui.hit_test(event.position)
		if target>=0:
			ui.focus = target
			keys.uses_pad = false
		if event is InputEventMouseButton and event.pressed:
			match event.button_index:
				MOUSE_BUTTON_LEFT:
					if target>=0: confirm()
				MOUSE_BUTTON_RIGHT: back()
				MOUSE_BUTTON_WHEEL_UP: ui.move_focus(-1)
				MOUSE_BUTTON_WHEEL_DOWN: ui.move_focus(1)
		return
	if ui.page==Folio.PLAY and fight.result==Bout.LIVE and not ui.replaying:
		keys.feed(event)


func _physics_process(_dt:float) -> void:
	if frozen or ui.page==Folio.TITLE: return
	if ui.replaying:
		if ui.half_speed:
			second_half = not second_half
			if not second_half: return
		tick(replay.next(fight.elapsed))
		return
	tick(keys.collect())


func tick(action:Array) -> void:
	var live := fight.result==Bout.LIVE
	if live: logbook.command(fight.elapsed,action[0],action[1],action[2])
	fight.tick(action[0],action[1],action[2])
	scene.sample(fight)
	bells.respond(fight)
	if live:
		logbook.watch(fight)
		ui.read_events(fight)
		if &"land" in fight.signals:
			shake = maxf(shake,.089 if fight.boss.move_id==Bout.Guard.SEAL else .034)
		if &"strike" in fight.signals:
			shake = maxf(shake,.053)
		if &"hurt" in fight.signals:
			shake = .127
		if fight.result!=Bout.LIVE:
			ui.last_time = float(fight.elapsed)/60.
			debug.visible = false
			if not automated and not ui.replaying and logbook.save_to("user://last-bout.json",fight)!=OK:
				ui.announce("本局记录未保存")
	if fight.finish_age==49:
		if ui.replaying:
			return_to_result()
			return
		ui.open(Folio.END)
		refresh_controls()


func _process(delta:float) -> void:
	present(Engine.get_physics_interpolation_fraction(),delta)


func present(f:float,delta:float) -> void:
	bells.balance(fight,ui.page==Folio.TITLE,delta)
	if embedded and not bells.muted and scene_gain<.99999:
		for stem in bells.bed: stem.volume_db+=linear_to_db(maxf(scene_gain,.00001))
	if ui.page==Folio.TITLE:
		title_time += delta
		scene.pose(fight,1.,title_time)
		var lens := scene.camera
		lens.position = Vector3(2.945+.36*sin(title_time*.131),1.455+.121*cos(title_time*.28),9.87+.241*cos(title_time*.203))
		lens.look_at(Vector3(-.457+.074*cos(title_time*.116),2.294,.13))
		lens.fov = 40.2
		scene.wind.ghost.position += Vector3(-.691,.57,-.227)
		scene.paint.far_field.position = lens.position
		scene.wake.paint(fight,scene,title_time)
	elif not frozen:
		if ui.half_speed:
			f = f*.5+(.0 if second_half else .5)
		phase += delta
		var shift := Vector3(sin(phase*137.),cos(phase*96.),sin(phase*83.)) * shake
		shake *= exp(-13.277*delta)
		var now := float(fight.frame)+(1. if fight.stopped else f)
		scene.pose(fight,f,now/60.,shift)
		scene.wake.paint(fight,scene,now/60.)
		if debug.visible: debug.diagnostic(fight,scene.camera)
	ui.pad = keys.uses_pad
	ui.present(fight,scene,delta)

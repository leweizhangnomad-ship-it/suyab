extends Node
## Own the two independent clocks and the fade. Input is routed exclusively
## to the current scene. The court retains its original standalone test path.
const Walk=preload("res://quarter/walk.gd")
const Court=preload("res://court.gd")
const HUD=preload("res://quarter/hud.gd")
var street:Walk
var court:Court
var veil:=ColorRect.new()
var theatre:=CanvasLayer.new()
var switching:=false
var playing:=false
var closing:=false
var gate_trip:=false
var tests:=false
var focus_away:=false
var fading:=.0
var through:=""


func _ready()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()>0 and args[0]=="duel-test":
		veil.free()
		theatre.free()
		get_tree().call_deferred("change_scene_to_file","res://court.tscn")
		return
	tests=args.size()>0 and args[0]=="walk-test"
	street=Walk.new()
	street.testing=tests
	street.playback=OS.has_feature("movie")
	street.chapter.connect(change)
	add_child(street)
	if not tests or (args.size()>1 and args[1] in ["flow","passage","live"]):
		prepare_court()
	theatre.layer=32
	add_child(theatre)
	theatre.add_child(veil)
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.color=Color("0b0d10",.0)
	get_tree().auto_accept_quit=false
	get_window().close_requested.connect(shutdown)
	get_window().focus_exited.connect(func():focus_away=true)
	get_window().focus_entered.connect(func():focus_away=false)
	if tests:
		set_process(false)
		var test:=preload("res://quarter/test.gd").new()
		var result:int=await test.run(street,args)
		await shutdown(result)


func change(destination:String)->void:
	if closing or switching: return
	if destination=="quit":
		shutdown()
		return
	switching=true
	through=destination
	fading=.0
	street.busy=true
	if playing:
		court.set_process_input(false)
		court.set_physics_process(false)
		court.keys.reset()
	if destination=="gate":
		street.audio.cue("hinge",.378)
	if not tests: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE


func prepare_court()->void:
	if court: return
	court=Court.new()
	court.embedded=true
	court.automated=tests
	court.playback=street.playback
	court.chapter.connect(change)
	add_child(court)
	court.active(false)
	court.scene.target.render_target_update_mode=SubViewport.UPDATE_ONCE


func _process(dt:float)->void:
	if switching: fade(dt)


func fade(dt:float)->void:
	if not switching or closing: return
	var crossing:=through=="gate"
	var length:=1.36 if crossing else .366
	var rise:=length+.214
	var finish:=rise+(.843 if crossing else .487)
	var before:=fading
	fading+=minf(.0667,dt)
	var opacity:=smoothstep(.0,length,fading)*(1.-smoothstep(rise,finish,fading))
	veil.color=Color("0b0d10",opacity)
	street.audio.scene_gain=1.-opacity
	if court: court.scene_gain=1.-opacity
	if before<length and fading>=length: swap()
	if fading<finish: return
	switching=false
	veil.color.a=.0
	street.audio.scene_gain=1.
	if playing:
		court.scene_gain=1.
		court.keys.reset()
		court.set_process_input(not tests)
		court.set_physics_process(not tests)
		if focus_away and not tests: court.pause_play()
		else: court.refresh_controls()
	else:
		street.busy=false
		if focus_away and not tests and not street.frozen: street.open_page(HUD.BREAK)


func swap()->void:
	if through in ["gate","duel","drill"]:
		gate_trip=through=="gate"
		prepare_court()
		street.active(false)
		court.ui.muted=street.mute
		court.scene.quality(street.reduced)
		court.keys.uses_pad=street.ui.pad
		court.keys.pad=street.device
		court.active(true)
		court.begin(through=="drill")
		court.present(1.,.0)
		court.set_process_input(false)
		court.set_physics_process(false)
		if tests and street.playback and not OS.has_feature("movie"): court.set_process(true)
		playing=true
		return
	if playing:
		street.mute=court.ui.muted
		street.ui.muted=street.mute
		street.ui.pad=court.keys.uses_pad
		street.device=court.keys.pad
		street.quality(court.scene.light)
		court.active(false)
		playing=false
		street.active(true)
		if gate_trip: street.arrival(true)
	match through:
		"title":
			street.open_page(HUD.TITLE)
		"entry","town":
			if not street.journey: street.arrival(false)
			else:
				street.ui.district=""
				street.open_page(HUD.ROAD)
		"restart": street.arrival(false)
	street.present(1.,.029)


func shutdown(status:=0)->void:
	if closing: return
	closing=true
	switching=false
	if not tests: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	street.active(false)
	var pending:=street.audio.close()
	if court:
		court.active(false)
		court.closing=true
		pending.append_array(court.bells.close())
	if not pending.is_empty():
		var deadline:=Time.get_ticks_msec()+1024
		for step in 80:
			await get_tree().process_frame
			if not pending.any(func(item:WeakRef): return item.get_ref()!=null): break
			if Time.get_ticks_msec()>=deadline: break
	get_tree().quit(status)

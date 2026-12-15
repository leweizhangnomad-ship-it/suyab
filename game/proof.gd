extends RefCounted
const Archive = preload("res://combat/record.gd")
const Bout = preload("res://combat/bout.gd")
const Folio = preload("res://ui/folio.gd")
var tape := Archive.new()
var expected := {}
var game
var active := false
var end_tick := 0
var last_input := 0
var report := {}


func load_trial(path:String) -> bool:
	var file := FileAccess.open(path,FileAccess.READ)
	if file==null or file.get_length()>2000000: return false
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary or parsed.get("format")!=Archive.FORMAT or parsed.get("hz")!=60: return false
	if not parsed.get("inputs") is Array or not parsed.get("events") is Array or not parsed.get("info") is Dictionary: return false
	if not parsed.info.has("ticks") or not parsed.info.has("outcome") or parsed.info.get("mode") not in ["practice","duel"]: return false
	end_tick = int(parsed.info.ticks)
	if end_tick<1 or end_tick>24000: return false
	var index := -1
	for row in parsed.inputs:
		if not row is Array or row.size()!=6: return false
		for number in row:
			if not (number is int or number is float) or not is_finite(number): return false
		if index>=int(row[0]) or row[0]>=end_tick or absf(row[1])>1.001 or absf(row[2])>1.001: return false
		index = int(row[0])
	expected = parsed
	tape.load_tape(parsed)
	return true


func send(key:Key) -> void:
	var e := InputEventKey.new()
	e.keycode = key
	e.pressed = true
	game._input(e)
	e.pressed = false
	game._input(e)


func start() -> void:
	if expected.info.mode=="practice": send(KEY_DOWN)
	send(KEY_ENTER)
	last_input = 0
	active = true


func step() -> void:
	if not active: return
	var trial: Bout = game.fight
	game.tick(tape.next(trial.elapsed))
	if trial.elapsed==end_tick:
		last_input = trial.elapsed
		var events = JSON.parse_string(JSON.stringify(game.logbook.events))
		var info = JSON.parse_string(JSON.stringify(game.logbook.summary(trial)))
		report["events_equal"] = JSON.stringify(events)==JSON.stringify(expected.events)
		report["summary_equal"] = JSON.stringify(info)==JSON.stringify(expected.info)
		report["replayed"] = info
	if trial.elapsed>=end_tick+185:
		active = false


func smoke() -> void:
	game.set_process(false)
	start()
	var ui: Folio = game.ui
	send(KEY_ESCAPE)
	var pause_ok: bool = ui.page==Folio.PAUSE and game.frozen
	send(KEY_H)
	pause_ok = pause_ok and ui.page==Folio.NOTES
	send(KEY_H)
	send(KEY_ESCAPE)
	pause_ok = pause_ok and not game.frozen and ui.page==Folio.PLAY
	send(KEY_G)
	var tool: bool = game.debug.visible
	send(KEY_G)
	for i in end_tick+185:
		step()
		if i%30==0: game.present(1.,.5)
	var result_ok: bool = ui.page==Folio.END or expected.info.outcome=="live"
	if ui.page==Folio.END:
		send(KEY_DOWN)
		send(KEY_ENTER)
		send(KEY_SPACE)
		for i in 60: game._physics_process(1./60.)
		result_ok = result_ok and game.fight.elapsed==30 and ui.replaying
		send(KEY_RIGHT)
		for i in 3: game._physics_process(1./60.)
		result_ok = result_ok and game.fight.elapsed==31 and ui.hold_replay
		send(KEY_ESCAPE)
		result_ok = result_ok and not ui.replaying and ui.page==Folio.END
	send(KEY_R)
	report["controls"] = pause_ok and tool and result_ok and game.fight.elapsed==0 and game.fight.signals.is_empty() and game.fight.view.locked


func run(app, args:PackedStringArray) -> int:
	if args.size()!=3 or args[1]!="check": return 2
	var test_name:=args[2]
	if test_name not in ["learning","practice","patient","still","interrupted","distance"]: return 2
	if not load_trial("res://tests/"+test_name+".json"): return 2
	game=app
	game.set_process_input(false)
	game.set_physics_process(false)
	smoke()
	var ok:bool=last_input==end_tick and report.get("events_equal",false) and report.get("summary_equal",false) and report.get("controls",false)
	print("BOUT check ",test_name," ",last_input," ticks, ","OK" if ok else "FAILED")
	return 0 if ok else 1

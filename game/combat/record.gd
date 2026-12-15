extends RefCounted
## Only game commands and their consequences. No raw keyboard or system events.
const Bout = preload("res://combat/bout.gd")
const Travel = preload("res://combat/travel.gd")
const FORMAT := "suyab-duel/1"
var inputs := []
var events := []
var last := Vector2.ZERO
var cursor := 0


func command(tick:int, move:Vector2, bits:int, pan:Vector2) -> void:
	if bits or move!=last or pan!=Vector2.ZERO:
		inputs.append([tick,move.x,move.y,bits,pan.x,pan.y])
	last = move


func next(tick:int) -> Array:
	if cursor<inputs.size() and int(inputs[cursor][0])==tick:
		var row: Array = inputs[cursor]
		last = Vector2(row[1],row[2])
		cursor += 1
		return [last,int(row[3]),Vector2(row[4],row[5])]
	return [last,0,Vector2.ZERO]


func watch(bout:Bout) -> void:
	for event in bout.signals:
		if event in [&"foot",&"tread"]:
			continue
		events.append({
			"tick":bout.elapsed-1, "step":bout.frame, "event":str(event),
			"hero":[bout.hero.action,bout.hero.age,bout.hero.hp,roundi(bout.hero.stamina*100)],
			"guard":[bout.boss.move_id,bout.boss.age,bout.boss.hp,bout.boss.beat],
			"i_frame":bout.hero.roll_safe(), "locked":bout.view.locked,
			"distance_mm":roundi(bout.hero.pos.distance_to(bout.boss.pos)*1000),
			"why":bout.last_reason if event==&"hurt" else ""})


func summary(bout:Bout) -> Dictionary:
	return {"mode":"practice" if bout.practice else "duel",
		"outcome":["live","won","lost"][bout.result],
		"ticks":bout.elapsed, "steps":bout.frame, "hero_hp":bout.hero.hp, "guard_hp":bout.boss.hp,
		"hits":bout.hits, "wounds":bout.wounds, "rolls":bout.rolls,
		"dodges":bout.dodges, "swings":bout.swings, "best":bout.best}


func save_to(path:String, bout:Bout) -> Error:
	var stream := FileAccess.open(path,FileAccess.WRITE)
	if stream==null:
		return FileAccess.get_open_error()
	stream.store_string(JSON.stringify({"format":FORMAT,"hz":Travel.RATE,"info":summary(bout),
		"inputs":inputs,"events":events},"",true,true)+"\n")
	var err := stream.get_error()
	stream.close()
	return err


func load_tape(data:Dictionary) -> void:
	assert(data.format==FORMAT and data.hz==Travel.RATE)
	inputs = data.inputs
	cursor = 0
	last = Vector2.ZERO
	events = []

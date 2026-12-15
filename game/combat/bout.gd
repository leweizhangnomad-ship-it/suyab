extends RefCounted
## Fixed-step authority independent of graphics, audio, UI and wall time.
const Pilot = preload("res://combat/pilgrim.gd")
const Guard = preload("res://combat/keeper.gd")
const Travel = preload("res://combat/travel.gd")
const View = preload("res://combat/view.gd")
const Stride = preload("res://actor/stride.gd")
const Keys = preload("res://combat/controls.gd")
enum {LIVE, WON, LOST}
var hero: Pilot
var boss: Guard
var view: View
var steps: Stride
var treads: Stride
var frame := 0
var elapsed := 0
var freeze := 0
var stopped := false
var result := LIVE
var finish_age := 0
var practice := false
var signals: Array[StringName] = []
var hits := 0
var wounds := 0
var dodges := 0
var rolls := 0
var swings := 0
var combo := 0
var best := 0
var last_reason := ""
var last_damage := 0
var last_strike := 0
var contact := Vector2.ZERO
var trace := Vector2.ZERO
var press_age := -1


func _init(training := false) -> void:
	practice = training
	var h := Vector2(-.79,3.13)
	var g := Vector2(.04,-2.03)
	hero = Pilot.new(h,g)
	boss = Guard.new(g,h,true)
	boss.drill = training
	view = View.new(hero,boss)
	steps = Stride.new(hero,false)
	treads = Stride.new(boss,true)


func tick(axis := Vector2.ZERO, flags := 0, pan := Vector2.ZERO) -> void:
	signals.clear()
	elapsed += 1
	var move := Vector2.ZERO
	hero.begin()
	boss.begin()
	if result==LIVE:
		if flags & Keys.EVADE:
			press_age = 0
		elif press_age>=0:
			press_age += 1
		view.update(hero,boss,pan,bool(flags & Keys.LOCK))
		move = view.axes(axis,hero,boss)
		hero.remember(flags,move)
	stopped = freeze>0
	if stopped:
		freeze -= 1
		return
	frame += 1
	if result!=LIVE:
		finish_age += 1
		boss.beat = 0
		boss.fresh = false
		hero.active_tick = false
		hero.just_started = false
		hero.flash = maxi(hero.flash-1,0)
		boss.hurt = maxi(boss.hurt-1,0)
		hero.age += 1
		boss.age += 1
		var peel := boss.pos.direction_to(hero.pos)
		var withdraw := 1.47*(smoothstep(18.,69.,finish_age+1.)-smoothstep(18.,69.,finish_age))
		if result==WON: hero.face(-peel,3.48)
		hero.integrate(Vector2.ZERO,peel*withdraw if result==WON else Vector2.ZERO)
		boss.integrate(Vector2.ZERO,-peel*withdraw*.53)
		Travel.separate(hero,boss)
		process_steps()
		return
	hero.advance(move,boss.pos,view.locked)
	boss.advance(hero)
	var brushing := hero.action==Pilot.ROLL and hero.roll_dir.dot(hero.pos.direction_to(boss.pos))>.25
	Travel.separate(hero,boss,hero.slip if brushing else 0.)
	process_steps()
	if hero.just_started:
		if hero.action==Pilot.ROLL:
			rolls += 1
			signals.append(&"roll")
		elif hero.action==Pilot.STRIKE:
			swings += 1
			signals.append(&"attack")
	if boss.fresh:
		signals.append(&"tell")
	if boss.beat:
		trace = boss.contact
		signals.append(&"land")
	if hero.connects(boss.pos):
		land_hit()
	if result==LIVE and boss.covers(hero):
		take_hit()


func process_steps() -> void:
	hero.finish()
	boss.finish()
	steps.advance(hero,hero.action==Pilot.ROLL)
	treads.advance(boss,boss.speed>4.)
	if hero.action==Pilot.MOVE and steps.contact:
		signals.append(&"foot")
	if boss.action==Guard.WALKING and treads.contact:
		signals.append(&"tread")


func land_hit() -> void:
	last_strike = Pilot.POWER[hero.sequence]
	boss.injure(last_strike,practice)
	contact = boss.pos+boss.pos.direction_to(hero.pos)*.65
	hits += 1
	combo += 1
	best = maxi(best,combo)
	signals.append(&"strike")
	freeze = 5 if hero.sequence==2 else 3
	if boss.hp==0:
		freeze = 7
		result = WON
		signals.append(&"victory")


func take_hit() -> void:
	boss.spent = true
	if hero.roll_safe():
		dodges += 1
		signals.append(&"evaded")
		return
	if hero.grace>0:
		return
	if hero.action==Pilot.ROLL:
		last_reason = "起身过早" if hero.age>=19 else "闪避稍晚"
	elif hero.action==Pilot.STRIKE:
		last_reason = "追击过深"
	elif hero.exhausted>0 or hero.stamina<Pilot.DODGE_COST:
		last_reason = "精力不足"
	elif boss.shape==Guard.LANE:
		last_reason = "留在冲势正面"
	elif boss.shape==Guard.SECTOR:
		last_reason = "仍在横扫范围"
	else:
		last_reason = "未避开落点"
	last_damage = boss.force
	hero.injure(last_damage,boss.pos.direction_to(hero.pos))
	wounds += 1
	combo = 0
	signals.append(&"hurt")
	freeze = 5
	if hero.hp==0:
		result = LOST
		signals.append(&"defeat")

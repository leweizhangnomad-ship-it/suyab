extends "res://combat/travel.gd"
## Input and commitment rules. Attack taps may form one short three-beat sequence.
const Keys = preload("res://combat/controls.gd")
enum {MOVE, ROLL, STRIKE, HURT, DOWN}
const LIFE := 100
const FOCUS := 100.
const DODGE_COST := 24.
const COST := [17,17,21]
const POWER := [11,12,16]
const REACH := [2.08,2.18,2.31]
const START := [13,15,20]
const NEXT := [26,28,44]
const READY := [39,42,51]
const CANCEL := [24,26,35]
const ROLL_TIME := 36
const BUFFER := 11
const REST := 27
const RECOVERY := .581

var hp := LIFE
var stamina := FOCUS
var action := MOVE
var age := 0
var sequence := 0
var attack_buf := 0
var evade_buf := 0
var saved_dir := Vector2.ZERO
var roll_dir := Vector2.ZERO
var slip := 0.
var touched := false
var grace := 0
var exhausted := 0
var recharge := 0
var flash := 0
var last_hit := Vector2.ZERO
var wanted := Vector2.ZERO
var just_started := false
var active_tick := false


func remember(bits: int, direction: Vector2) -> void:
	if bits & Keys.EVADE:
		evade_buf = BUFFER
		saved_dir = direction
		attack_buf = 0
	elif bits & Keys.ATTACK:
		attack_buf = BUFFER


func can_roll() -> bool:
	match action:
		MOVE: return true
		ROLL: return age>=34
		STRIKE: return age>=CANCEL[sequence]
		HURT: return age>=17
	return false


func can_attack() -> bool:
	match action:
		MOVE: return true
		ROLL: return age>=29
		STRIKE: return sequence<2 and age>=NEXT[sequence]
		HURT: return age>=22
	return false


func spend(cost: float) -> bool:
	if stamina+.0001<cost:
		exhausted = 15
		return false
	stamina = maxf(0.,stamina-cost)
	recharge = REST
	return true


func enter(state: int) -> void:
	action = state
	age = 0
	just_started = true
	touched = false


func roll_safe() -> bool:
	return action==ROLL and age>=3 and age<19


func advance(move: Vector2, other: Vector2, locked: bool) -> void:
	age += 1
	just_started = false
	active_tick = false
	exhausted = maxi(0,exhausted-1)
	flash = maxi(0,flash-1)
	grace = maxi(0,grace-1)
	recharge = maxi(0,recharge-1)
	wanted = move
	if action==DOWN:
		velocity = Vector2.ZERO
		return
	if (action==ROLL and age>=ROLL_TIME) or (action==STRIKE and age>=READY[sequence]) or (action==HURT and age>=23):
		enter(MOVE)
	if recharge==0 and action!=HURT:
		stamina = minf(FOCUS,stamina+RECOVERY)
	var towards := pos.direction_to(other)
	if evade_buf>0 and can_roll():
		if spend(DODGE_COST):
			roll_dir = saved_dir.normalized() if saved_dir.length_squared()>.014 else -front()
			var lateral := roll_dir.dot(right(towards))
			slip = signf(lateral) if absf(lateral)>.03 else 1.
			enter(ROLL)
			evade_buf = 0
			attack_buf = 0
	elif attack_buf>0 and can_attack():
		var chosen := sequence+1 if action==STRIKE else 0
		if spend(COST[chosen]):
			sequence = chosen
			enter(STRIKE)
			attack_buf = 0
	attack_buf = maxi(0,attack_buf-1)
	evade_buf = maxi(0,evade_buf-1)
	match action:
		MOVE:
			face(towards if locked else move,14.)
			integrate(move*WALK)
		ROLL:
			var t := float(age)
			var dist := 3.16*(smoothstep(-3.,30.,t+1.)-smoothstep(-3.,30.,t))
			integrate(Vector2.ZERO,roll_dir*dist,true)
		STRIKE:
			if age<START[sequence]-2:
				face(towards if locked else move,13.)
			var start := float(START[sequence])
			var a := smoothstep(start-10.,start+3.,age)
			var b := smoothstep(start-10.,start+3.,age+1.)
			var drive := .51 if sequence<2 else .714
			integrate(Vector2.ZERO,front()*drive*(b-a),true)
			active_tick = age>=START[sequence] and age<START[sequence]+5
		HURT:
			integrate(Vector2.ZERO,Vector2.ZERO,true)


func connects(other: Vector2) -> bool:
	if action!=STRIKE or not active_tick or touched:
		return false
	var delta := other-pos
	if delta.length()>REACH[sequence] or delta.normalized().dot(front())<(.44 if sequence==2 else .29):
		return false
	touched = true
	return true


func injure(damage: int, away: Vector2) -> void:
	hp = maxi(0,hp-damage)
	attack_buf = 0
	evade_buf = 0
	flash = 14
	grace = 39
	recharge = maxi(recharge,14)
	last_hit = away
	shove = away*(5.58 if damage>=30 else 4.11)
	enter(DOWN if hp==0 else HURT)

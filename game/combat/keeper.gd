extends "res://combat/travel.gd"
## The keeper only sees position and distance. Once committed, an attack cannot
## turn to follow a late dodge. Each stroke consumes at most one contact.
enum {WALKING, CAST, FALLEN}
enum {SEAL, GALE, PAIR, RUSH}
enum {CIRCLE, SECTOR, LANE}
const NAMES := ["封门","横风","回铃","踏沙"]
const LIFE := 386
const TIMING := [
	# aim until, impact, active steps, damage, reach / radius, half-angle / lane half-width
	[67,90,5,34,1.59,0.],
	[29,43,5,24,3.043,1.33],
	[36,51,5,20,2.996,1.274],
	[44,69,6,28,2.71,1.031],
	[93,113,6,29,3.27,1.477]]
const RECOVER := [165,94,179,135]
const SONG := [SEAL,GALE,PAIR,SEAL,PAIR,GALE,SEAL,GALE,PAIR,GALE]
const RESPITE := [27,22,31,24,24,31,20]
var hp := LIFE
var action := WALKING
var age := 0
var move_id := SEAL
var impact_at := 90
var recover_at := 165
var fixed_at := 67
var contact := Vector2.ZERO
var origin := Vector2.ZERO
var radius_hit := 1.59
var width := .0
var active_steps := 5
var shape := CIRCLE
var hurt := 0
var beat := 0
var force := 34
var spent := false
var casts := 0
var fresh := false
var wait := 38
var drill := false
var reply := false
var dash := .0
var phrase := 0
var withdrawal := 0


func start_cast(player, move:=SEAL) -> void:
	action = CAST
	move_id = move
	age = 0
	origin = pos
	casts += 1
	recover_at = RECOVER[move]
	prepare(false)
	aim(player)


func prepare(second:bool) -> void:
	reply = second
	fresh = true
	spent = false
	var spec: Array = TIMING[4 if second else move_id]
	fixed_at = spec[0]
	impact_at = spec[1]
	active_steps = spec[2]
	force = spec[3]
	radius_hit = spec[4]
	width = spec[5]
	shape = CIRCLE if move_id==SEAL else (LANE if move_id==RUSH else SECTOR)


func aim(player) -> void:
	var distance := pos.distance_to(player.pos)
	match move_id:
		SEAL:
			contact = (pos+front()*clampf(distance,1.63,3.64)+right(front())*.135).limit_length(RIM+.18)
		RUSH:
			dash = clampf(distance-1.735,.56,5.314)
		GALE, PAIR:
			dash = clampf(distance-1.885,.27,1.125 if reply else .725)


func approach(player) -> bool:
	var toward := pos.direction_to(player.pos)
	var distance := pos.distance_to(player.pos)
	face(toward,4.1)
	if withdrawal>0:
		# Let the traveller follow or let the gap grow into a charge.
		withdrawal -= 1
		integrate(-toward*minf(4.28,maxf(0.,(4.98-distance)*3.1)))
		return false
	var ready := age>=wait and front().dot(toward)>.72
	var selected: int = SEAL if drill else SONG[phrase%SONG.size()]
	var reach := 3.94 if selected==SEAL else 3.37
	if ready and distance<reach:
		start_cast(player,selected)
		phrase += 1
		return true
	if not drill and distance>=reach and distance<=7.96 and ready and (casts>0 or age>=65):
		if move_id!=RUSH or age>=wait+38:
			start_cast(player,RUSH)
			return true
	integrate(toward*minf(2.05 if drill else 2.328,maxf(0.,(distance-2.67)*3.)))
	return false


func advance(player) -> void:
	hurt = maxi(0,hurt-1)
	age += 1
	fresh = false
	beat = 0
	if action==CAST and age>=recover_at:
		action = WALKING
		age = 0
		wait = 20 if drill else RESPITE[(casts-1)%RESPITE.size()]
		if move_id==PAIR and not drill and phrase%10 in [3,9]:
			withdrawal = 43
			wait = 51
	if action==WALKING and not approach(player):
		return
	if action!=CAST:
		return
	if move_id==PAIR and age==63:
		prepare(true)
	if age<=fixed_at:
		face(player.pos-pos,3.27 if move_id!=RUSH else 2.694)
		aim(player)
	var from := float(impact_at)-14.
	var to := float(impact_at)+1.
	var distance := dash
	match move_id:
		SEAL:
			from = 75.
			to = 94.
			distance = .47
		RUSH:
			from = 45.
			to = 68.
		PAIR:
			if reply: from -= 3.
	var advance_by := distance*(smoothstep(from,to,age+1.)-smoothstep(from,to,age))
	if move_id==RUSH:
		# The charge cannot carry the other character through the whole courtyard.
		var delta:Vector2 = player.pos-pos
		if delta.dot(front())>.0:
			advance_by = minf(advance_by,maxf(.0,delta.length()-GAP))
	integrate(Vector2.ZERO,front()*advance_by,true)
	if shape!=CIRCLE:
		contact = pos+front()*minf(radius_hit,2.086)
	if age==impact_at:
		beat = 2 if reply else 1


func active() -> bool:
	return action==CAST and age>=impact_at and age<impact_at+active_steps


func inside(point:Vector2) -> bool:
	var offset := point-pos
	match shape:
		CIRCLE:
			return point.distance_to(contact)<=radius_hit
		SECTOR:
			return offset.length()<=radius_hit and offset.normalized().dot(front())>=cos(width)
		LANE:
			var depth := offset.dot(front())
			return depth>.0 and depth<=radius_hit and absf(offset.dot(right(front())))<=width
	return false


func covers(player) -> bool:
	return active() and not spent and inside(player.pos)


func injure(power: int, practice: bool) -> void:
	hp = LIFE if practice else maxi(0,hp-power)
	hurt = 9
	if hp==0:
		action = FALLEN
		age = 0
		velocity = Vector2.ZERO
